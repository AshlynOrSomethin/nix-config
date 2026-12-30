(() => {
  // --- Copy server address button ---
  const copyBtn = document.getElementById("copy-ip");
  const copyLabel = document.getElementById("copy-label");
  const serverIp = document.getElementById("server-ip")?.textContent?.trim() || "pulsar.ltd";

  if (copyBtn && copyLabel) {
    let resetTimer = null;
    copyBtn.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(serverIp);
      } catch {
        const helper = document.createElement("textarea");
        helper.value = serverIp;
        helper.setAttribute("readonly", "");
        helper.style.position = "fixed";
        helper.style.opacity = "0";
        document.body.appendChild(helper);
        helper.select();
        document.execCommand("copy");
        document.body.removeChild(helper);
      }
      copyBtn.classList.add("copied");
      copyLabel.textContent = "Copied!";
      clearTimeout(resetTimer);
      resetTimer = setTimeout(() => {
        copyBtn.classList.remove("copied");
        copyLabel.textContent = "Copy IP";
      }, 2000);
    });
  }

  // --- Optional live player count check ---
  const statusPill = document.getElementById("network-status");
  const statusText = document.getElementById("status-text");
  const playerCount = document.getElementById("player-count");

  if (statusPill && statusText) {
    fetch("https://api.mcsrvstat.us/3/pulsar.ltd", { mode: "cors" })
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (!data) return;
        if (data.online) {
          const online = data.players?.online ?? 0;
          const max = data.players?.max ?? 500;
          statusPill.classList.add("is-online");
          statusText.textContent = `Online \u00b7 ${online}/${max}`;
          if (playerCount) {
            playerCount.textContent = `${online} / ${max} players online`;
          }
        } else {
          statusPill.classList.add("is-offline");
          statusText.textContent = "Offline";
        }
      })
      .catch(() => {
        // Leave the default badge if the status API cannot be reached.
      });
  }

  // --- Animated starfield canvas ---
  const canvas = document.getElementById("starfield");
  if (!canvas) return;
  const ctx = canvas.getContext("2d");
  if (!ctx) return;

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  let width = 0;
  let height = 0;
  let dpr = 1;
  let stars = [];
  let shootingStars = [];
  let lastTime = 0;
  let nextMeteor = 2600;

  const tints = [
    [255, 255, 255],
    [186, 230, 253],
    [221, 214, 254],
    [251, 207, 232],
    [199, 210, 254],
  ];

  function createStar(randomY = true) {
    const layer = Math.random();
    const tint = tints[Math.floor(Math.random() * tints.length)];
    return {
      x: Math.random() * width,
      y: randomY ? Math.random() * height : -4,
      r: layer < 0.72 ? 0.65 + Math.random() * 0.7 : 1.15 + Math.random() * 1.15,
      speed: (0.008 + layer * 0.032) * (height / 900 + 0.5),
      driftX: (layer * 0.008) - 0.002,
      baseAlpha: 0.28 + Math.random() * 0.55,
      twinkleSpeed: 0.001 + Math.random() * 0.0028,
      twinklePhase: Math.random() * Math.PI * 2,
      tint,
    };
  }

  function resize() {
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    width = window.innerWidth;
    height = window.innerHeight;
    canvas.width = Math.floor(width * dpr);
    canvas.height = Math.floor(height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

    const count = Math.min(280, Math.max(95, Math.floor((width * height) / 5600)));
    stars = Array.from({ length: count }, () => createStar(true));
  }

  function spawnShootingStar() {
    const startX = Math.random() * width * 0.85;
    const startY = Math.random() * height * 0.42;
    const angle = Math.PI * (0.14 + Math.random() * 0.1);
    const speed = 0.55 + Math.random() * 0.38;
    shootingStars.push({
      x: startX,
      y: startY,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed,
      len: 110 + Math.random() * 90,
      life: 0,
      maxLife: 780 + Math.random() * 420,
    });
  }

  function drawFrame(now) {
    const dt = lastTime ? Math.min(50, now - lastTime) : 16;
    lastTime = now;

    ctx.clearRect(0, 0, width, height);

    for (const s of stars) {
      if (!reducedMotion) {
        s.y += s.speed * dt;
        s.x += s.driftX * dt;
        if (s.y > height + 4) {
          s.y = -4;
          s.x = Math.random() * width;
        }
        if (s.x < -4) s.x = width + 4;
        if (s.x > width + 4) s.x = -4;
      }

      const twinkle = reducedMotion
        ? 1
        : 0.68 + 0.32 * Math.sin(now * s.twinkleSpeed + s.twinklePhase);
      const alpha = s.baseAlpha * twinkle;
      const [r, g, b] = s.tint;

      ctx.beginPath();
      ctx.fillStyle = `rgba(${r}, ${g}, ${b}, ${alpha.toFixed(3)})`;
      ctx.arc(s.x, s.y, s.r, 0, Math.PI * 2);
      ctx.fill();

      if (s.r > 1.7) {
        ctx.beginPath();
        ctx.fillStyle = `rgba(${r}, ${g}, ${b}, ${(alpha * 0.18).toFixed(3)})`;
        ctx.arc(s.x, s.y, s.r * 2.8, 0, Math.PI * 2);
        ctx.fill();
      }
    }

    if (!reducedMotion) {
      nextMeteor -= dt;
      if (nextMeteor <= 0) {
        spawnShootingStar();
        nextMeteor = 3800 + Math.random() * 5200;
      }

      for (let i = shootingStars.length - 1; i >= 0; i--) {
        const m = shootingStars[i];
        m.life += dt;
        m.x += m.vx * dt;
        m.y += m.vy * dt;

        const progress = m.life / m.maxLife;
        if (progress >= 1) {
          shootingStars.splice(i, 1);
          continue;
        }

        const fade = Math.sin(progress * Math.PI);
        const mag = Math.hypot(m.vx, m.vy) || 1;
        const tailX = m.x - (m.vx / mag) * m.len;
        const tailY = m.y - (m.vy / mag) * m.len;

        const grad = ctx.createLinearGradient(tailX, tailY, m.x, m.y);
        grad.addColorStop(0, "rgba(167, 139, 250, 0)");
        grad.addColorStop(0.6, `rgba(125, 211, 252, ${(fade * 0.45).toFixed(3)})`);
        grad.addColorStop(1, `rgba(255, 255, 255, ${(fade * 0.95).toFixed(3)})`);

        ctx.beginPath();
        ctx.strokeStyle = grad;
        ctx.lineWidth = 1.6;
        ctx.lineCap = "round";
        ctx.moveTo(tailX, tailY);
        ctx.lineTo(m.x, m.y);
        ctx.stroke();
      }

      requestAnimationFrame(drawFrame);
    }
  }

  resize();
  window.addEventListener("resize", resize);
  requestAnimationFrame(drawFrame);
})();
