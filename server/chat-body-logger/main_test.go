package main

import (
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestLogsChatBodiesAndPreservesStreamingResponse(t *testing.T) {
	const requestBody = `{"model":"gemma4-26b-a4b","messages":[{"role":"user","content":"private prompt"}],"stream":true}`
	const responseBody = "data: {\"choices\":[{\"delta\":{\"content\":\"private reply\"}}]}\n\n"

	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/chat/completions" {
			t.Errorf("unexpected upstream path: %s", r.URL.Path)
		}
		if got := r.Header.Get("Authorization"); got != "" {
			t.Errorf("authorization header reached model backend: %q", got)
		}
		w.Header().Set("Content-Type", "text/event-stream")
		w.WriteHeader(http.StatusOK)
		_, _ = io.WriteString(w, responseBody)
		w.(http.Flusher).Flush()
	}))
	defer upstream.Close()

	target, err := url.Parse(upstream.URL)
	if err != nil {
		t.Fatal(err)
	}
	logDir := t.TempDir()
	logger, err := newBodyLogger(logDir)
	if err != nil {
		t.Fatal(err)
	}
	handler := &chatLoggerHandler{proxy: newReverseProxy(target), logger: logger}

	req := httptest.NewRequest(http.MethodPost, "/v1/chat/completions", strings.NewReader(requestBody))
	req.Header.Set("Authorization", "Bearer must-not-be-logged")
	recorder := httptest.NewRecorder()
	handler.ServeHTTP(recorder, req)

	if recorder.Code != http.StatusOK {
		t.Fatalf("unexpected status: %d", recorder.Code)
	}
	if got := recorder.Body.String(); got != responseBody {
		t.Fatalf("response body changed: %q", got)
	}

	logPath := filepath.Join(logDir, logPrefix+time.Now().Format("2006-01-02")+logSuffix)
	logBytes, err := os.ReadFile(logPath)
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(logBytes), "must-not-be-logged") {
		t.Fatal("authorization header was written to the chat log")
	}

	var record struct {
		Timestamp    time.Time       `json:"timestamp"`
		RequestBody  json.RawMessage `json:"request_body"`
		ResponseBody json.RawMessage `json:"response_body"`
	}
	if err := json.Unmarshal(logBytes, &record); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(record.RequestBody), "private prompt") {
		t.Fatalf("request body missing from log: %s", record.RequestBody)
	}
	var loggedResponse string
	if err := json.Unmarshal(record.ResponseBody, &loggedResponse); err != nil {
		t.Fatal(err)
	}
	if loggedResponse != responseBody {
		t.Fatalf("response body missing or changed: %q", loggedResponse)
	}
}

func TestDoesNotLogNonChatRequests(t *testing.T) {
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		_, _ = io.WriteString(w, `{"models":[]}`)
	}))
	defer upstream.Close()

	target, err := url.Parse(upstream.URL)
	if err != nil {
		t.Fatal(err)
	}
	logDir := t.TempDir()
	logger, err := newBodyLogger(logDir)
	if err != nil {
		t.Fatal(err)
	}
	handler := &chatLoggerHandler{proxy: newReverseProxy(target), logger: logger}

	req := httptest.NewRequest(http.MethodGet, "/v1/models", nil)
	recorder := httptest.NewRecorder()
	handler.ServeHTTP(recorder, req)

	entries, err := os.ReadDir(logDir)
	if err != nil {
		t.Fatal(err)
	}
	if len(entries) != 0 {
		t.Fatalf("non-chat request was logged: %v", entries)
	}
}

func TestPrunesOnlyChatLogsOlderThanSevenDays(t *testing.T) {
	logDir := t.TempDir()
	logger, err := newBodyLogger(logDir)
	if err != nil {
		t.Fatal(err)
	}

	now := time.Now()
	oldLog := filepath.Join(logDir, logPrefix+"old"+logSuffix)
	recentLog := filepath.Join(logDir, logPrefix+"recent"+logSuffix)
	unrelated := filepath.Join(logDir, "other.jsonl")
	for _, path := range []string{oldLog, recentLog, unrelated} {
		if err := os.WriteFile(path, []byte("{}\n"), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	oldTime := now.Add(-logRetention - time.Hour)
	if err := os.Chtimes(oldLog, oldTime, oldTime); err != nil {
		t.Fatal(err)
	}
	if err := os.Chtimes(unrelated, oldTime, oldTime); err != nil {
		t.Fatal(err)
	}

	if err := logger.prune(now); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(oldLog); !os.IsNotExist(err) {
		t.Fatalf("expired chat log was not removed: %v", err)
	}
	for _, path := range []string{recentLog, unrelated} {
		if _, err := os.Stat(path); err != nil {
			t.Fatalf("file was incorrectly removed: %s: %v", path, err)
		}
	}
}
