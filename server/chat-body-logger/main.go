package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"os/signal"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"
)

const (
	listenAddress  = "127.0.0.1:36531"
	upstreamURL    = "http://127.0.0.1:36530"
	maxRequestBody = 16 << 20
	logPrefix      = "chat-bodies-"
	logSuffix      = ".jsonl"
	logRetention   = 7 * 24 * time.Hour
)

type bodyLogRecord struct {
	Timestamp    time.Time       `json:"timestamp"`
	RequestBody  json.RawMessage `json:"request_body"`
	ResponseBody json.RawMessage `json:"response_body"`
}

type bodyLogger struct {
	dir string
	mu  sync.Mutex
}

func newBodyLogger(dir string) (*bodyLogger, error) {
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return nil, fmt.Errorf("create chat log directory: %w", err)
	}
	if err := os.Chmod(dir, 0o700); err != nil {
		return nil, fmt.Errorf("secure chat log directory: %w", err)
	}

	logger := &bodyLogger{dir: dir}
	if err := logger.prune(time.Now()); err != nil {
		return nil, fmt.Errorf("prune expired chat logs: %w", err)
	}
	return logger, nil
}

func (l *bodyLogger) append(requestBody, responseBody []byte, at time.Time) error {
	responseValue := responseBodyValue(responseBody)
	record := bodyLogRecord{
		Timestamp:    at.UTC(),
		RequestBody:  bodyValue(requestBody),
		ResponseBody: responseValue,
	}
	encoded, err := json.Marshal(record)
	if err != nil {
		return fmt.Errorf("encode chat log record: %w", err)
	}
	encoded = append(encoded, '\n')

	name := logPrefix + at.Format("2006-01-02") + logSuffix
	path := filepath.Join(l.dir, name)

	l.mu.Lock()
	defer l.mu.Unlock()

	file, err := os.OpenFile(path, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o600)
	if err != nil {
		return fmt.Errorf("open chat log: %w", err)
	}
	if err := file.Chmod(0o600); err != nil {
		_ = file.Close()
		return fmt.Errorf("secure chat log file: %w", err)
	}
	if _, err := file.Write(encoded); err != nil {
		_ = file.Close()
		return fmt.Errorf("write chat log: %w", err)
	}
	if err := file.Close(); err != nil {
		return fmt.Errorf("close chat log: %w", err)
	}
	return nil
}

func bodyValue(body []byte) json.RawMessage {
	if json.Valid(body) {
		return append(json.RawMessage(nil), body...)
	}
	encoded, _ := json.Marshal(string(body))
	return encoded
}

func responseBodyValue(body []byte) json.RawMessage {
	return bodyValue(body)
}

func (l *bodyLogger) prune(now time.Time) error {
	entries, err := os.ReadDir(l.dir)
	if err != nil {
		return fmt.Errorf("read chat log directory: %w", err)
	}

	cutoff := now.Add(-logRetention)
	for _, entry := range entries {
		name := entry.Name()
		if entry.IsDir() || !strings.HasPrefix(name, logPrefix) || !strings.HasSuffix(name, logSuffix) {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			return fmt.Errorf("stat chat log %q: %w", name, err)
		}
		if info.ModTime().Before(cutoff) {
			if err := os.Remove(filepath.Join(l.dir, name)); err != nil {
				return fmt.Errorf("remove expired chat log %q: %w", name, err)
			}
		}
	}
	return nil
}

type captureResponseWriter struct {
	http.ResponseWriter
	body bytes.Buffer
}

func (w *captureResponseWriter) Write(p []byte) (int, error) {
	n, err := w.ResponseWriter.Write(p)
	if n > 0 {
		_, _ = w.body.Write(p[:n])
	}
	return n, err
}

func (w *captureResponseWriter) Flush() {
	if flusher, ok := w.ResponseWriter.(http.Flusher); ok {
		flusher.Flush()
	}
}

func (w *captureResponseWriter) Unwrap() http.ResponseWriter {
	return w.ResponseWriter
}

type chatLoggerHandler struct {
	proxy  *httputil.ReverseProxy
	logger *bodyLogger
}

func (h *chatLoggerHandler) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost || r.URL.Path != "/v1/chat/completions" {
		h.proxy.ServeHTTP(w, r)
		return
	}

	requestBody, err := io.ReadAll(io.LimitReader(r.Body, maxRequestBody+1))
	if err != nil {
		http.Error(w, "failed to read request body", http.StatusBadRequest)
		return
	}
	if len(requestBody) > maxRequestBody {
		http.Error(w, "request body too large", http.StatusRequestEntityTooLarge)
		return
	}

	_ = r.Body.Close()
	r.Body = io.NopCloser(bytes.NewReader(requestBody))
	r.ContentLength = int64(len(requestBody))
	r.TransferEncoding = nil
	r.Header.Del("Authorization")

	captured := &captureResponseWriter{ResponseWriter: w}
	h.proxy.ServeHTTP(captured, r)

	if err := h.logger.append(requestBody, captured.body.Bytes(), time.Now()); err != nil {
		log.Printf("failed to write chat body log: %v", err)
	}
}

func newReverseProxy(target *url.URL) *httputil.ReverseProxy {
	proxy := httputil.NewSingleHostReverseProxy(target)
	proxy.FlushInterval = -1
	proxy.ErrorLog = log.New(os.Stderr, "chat-body-proxy: ", log.LstdFlags)
	proxy.ErrorHandler = func(w http.ResponseWriter, _ *http.Request, err error) {
		log.Printf("model backend request failed: %v", err)
		http.Error(w, "model backend unavailable", http.StatusBadGateway)
	}
	return proxy
}

func main() {
	logDir := os.Getenv("CHAT_BODY_LOG_DIR")
	if logDir == "" {
		log.Fatal("CHAT_BODY_LOG_DIR is required")
	}
	logger, err := newBodyLogger(logDir)
	if err != nil {
		log.Fatal(err)
	}

	target, err := url.Parse(upstreamURL)
	if err != nil {
		log.Fatal(err)
	}
	proxy := newReverseProxy(target)
	handler := &chatLoggerHandler{proxy: proxy, logger: logger}
	server := &http.Server{
		Addr:              listenAddress,
		Handler:           handler,
		ReadHeaderTimeout: 10 * time.Second,
		IdleTimeout:       90 * time.Second,
	}

	go func() {
		ticker := time.NewTicker(24 * time.Hour)
		defer ticker.Stop()
		for range ticker.C {
			if err := logger.prune(time.Now()); err != nil {
				log.Printf("failed to prune expired chat logs: %v", err)
			}
		}
	}()

	listener, err := net.Listen("tcp", server.Addr)
	if err != nil {
		log.Fatal(err)
	}
	go func() {
		if err := server.Serve(listener); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("chat-body-logger stopped: %v", err)
		}
	}()

	signals := make(chan os.Signal, 1)
	signal.Notify(signals, syscall.SIGINT, syscall.SIGTERM)
	<-signals

	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := server.Shutdown(ctx); err != nil {
		log.Printf("chat-body-logger shutdown failed: %v", err)
	}
}
