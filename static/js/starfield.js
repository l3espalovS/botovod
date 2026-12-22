/* starfield: циановые частицы + линии-созвездия (NOVA UI v2) */
(function () {
  if (window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  var c = document.createElement("canvas");
  c.setAttribute("aria-hidden", "true");
  c.style.cssText = "position:fixed;inset:0;z-index:-1;pointer-events:none;";
  document.body.appendChild(c);
  var x = c.getContext("2d"), W, H,
      dpr = Math.min(window.devicePixelRatio || 1, 2),
      stars = [];
  function size() {
    W = c.width = innerWidth * dpr; H = c.height = innerHeight * dpr;
    c.style.width = innerWidth + "px"; c.style.height = innerHeight + "px";
  }
  size(); addEventListener("resize", size);
  var N = Math.min(110, Math.round(innerWidth * innerHeight / 16000));
  for (var i = 0; i < N; i++) stars.push({
    x: Math.random(), y: Math.random(),
    r: (Math.random() * 1.3 + 0.4) * dpr,
    s: (Math.random() * 0.05 + 0.012) * dpr,
    p: Math.random() * 6.283
  });
  var LINK = 115 * dpr;
  function frame(t) {
    x.clearRect(0, 0, W, H);
    var i, j, s;
    for (i = 0; i < stars.length; i++) {
      s = stars[i]; s.x += s.s; if (s.x > 1.02) s.x = -0.02;
      var tw = 0.55 + 0.45 * Math.sin(t / 900 + s.p);
      x.beginPath(); x.arc(s.x * W, s.y * H, s.r, 0, 6.283);
      x.fillStyle = "rgba(130,225,255," + (0.4 * tw).toFixed(3) + ")"; x.fill();
    }
    x.lineWidth = 0.6 * dpr;
    for (i = 0; i < stars.length; i++) for (j = i + 1; j < stars.length; j++) {
      var a = stars[i], b = stars[j],
          dx = (a.x - b.x) * W, dy = (a.y - b.y) * H,
          d = Math.sqrt(dx * dx + dy * dy);
      if (d < LINK) {
        x.strokeStyle = "rgba(0,229,255," + (0.10 * (1 - d / LINK)).toFixed(3) + ")";
        x.beginPath(); x.moveTo(a.x * W, a.y * H); x.lineTo(b.x * W, b.y * H); x.stroke();
      }
    }
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
})();
