(function () {
  'use strict';
  var cv = document.getElementById('starfield');
  if (!cv) return;
  var reduce = window.matchMedia &&
      matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (reduce) { cv.style.display = 'none'; return; }

  var ctx = cv.getContext('2d');
  if (!ctx) return;

  var mob = window.matchMedia('(max-width: 768px)').matches;
  var W, H, layers, nodes, shoot, nextShoot, mx = 0, my = 0, px = 0, py = 0;

  function rnd(a, b) { return a + Math.random() * (b - a); }

  /* три слоя звёзд: разная скорость = глубина (параллакс) */
  var LAYERS = [
    { n: mob ? 70 : 130, s: .10, rMax: 1.0, aMax: .55 },
    { n: mob ? 40 : 80,  s: .22, rMax: 1.5, aMax: .85 },
    { n: mob ? 16 : 34,  s: .45, rMax: 2.2, aMax: 1.0 }
  ];

  function build() {
    layers = LAYERS.map(function (L) {
      var st = [];
      for (var i = 0; i < L.n; i++)
        st.push({ x: Math.random() * W, y: Math.random() * H,
                  r: rnd(.3, L.rMax), a: rnd(.25, L.aMax),
                  tw: Math.random() * 6.28, tws: rnd(.5, 2) });
      return { stars: st, s: L.s };
    });
    nodes = [];
    var nn = mob ? 20 : 38;
    for (var j = 0; j < nn; j++)
      nodes.push({ x: Math.random() * W, y: Math.random() * H,
                   vx: rnd(-.30, .30), vy: rnd(-.30, .30),
                   ph: Math.random() * 6.28 });
    shoot = null; nextShoot = rnd(3, 8);
  }

  function size() {
    var dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    W = window.innerWidth; H = window.innerHeight;
    cv.width = Math.floor(W * dpr); cv.height = Math.floor(H * dpr);
    cv.style.width = W + 'px'; cv.style.height = H + 'px';
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
  size(); build();
  window.addEventListener('resize', function () { size(); build(); });

  /* параллакс за курсором -- только на ПК */
  if (!mob && 'onmousemove' in window)
    window.addEventListener('mousemove', function (e) {
      mx = e.clientX / W - .5; my = e.clientY / H - .5;
    });

  var t = 0, raf = null;

  function frame() {
    raf = requestAnimationFrame(frame);
    t += .016;

    px += (mx - px) * .03; py += (my - py) * .03;

    ctx.clearRect(0, 0, W, H);

    /* звёзды: параллакс + мерцание */
    for (var li = 0; li < layers.length; li++) {
      var L = layers[li];
      var ox = px * 18 * (li + 1), oy = py * 10 * (li + 1);
      for (var i = 0; i < L.stars.length; i++) {
        var s = L.stars[i];
        s.y += L.s; if (s.y > H + 3) s.y = -3;
        ctx.globalAlpha = s.a * (.55 + .45 * Math.sin(t * s.tws + s.tw));
        ctx.fillStyle = li === 2 ? '#7DD3FC' : '#BFEFFF';
        ctx.beginPath(); ctx.arc(s.x + ox, s.y + oy, s.r, 0, 6.283); ctx.fill();
      }
    }

    /* созвездия: узлы дрейфуют, линии пульсируют */
    for (var k = 0; k < nodes.length; k++) {
      var n = nodes[k];
      n.x += n.vx; n.y += n.vy;
      if (n.x < -20) n.x = W + 20;
      if (n.x > W + 20) n.x = -20;
      if (n.y < -20) n.y = H + 20;
      if (n.y > H + 20) n.y = -20;
    }
    ctx.lineWidth = 1;
    for (var a2 = 0; a2 < nodes.length; a2++)
      for (var b2 = a2 + 1; b2 < nodes.length; b2++) {
        var A = nodes[a2], B = nodes[b2];
        var dx = A.x - B.x, dy = A.y - B.y, d = dx * dx + dy * dy;
        if (d < 22500) {
          ctx.globalAlpha = .16 * (1 - d / 22500) * (.7 + .3 * Math.sin(t + a2));
          ctx.strokeStyle = '#00E5FF';
          ctx.beginPath(); ctx.moveTo(A.x, A.y); ctx.lineTo(B.x, B.y); ctx.stroke();
        }
      }
    for (var m = 0; m < nodes.length; m++) {
      var q = nodes[m];
      ctx.globalAlpha = .55 + .35 * Math.sin(t * 1.3 + q.ph);
      ctx.fillStyle = '#22D3EE';
      ctx.beginPath(); ctx.arc(q.x, q.y, 1.8, 0, 6.283); ctx.fill();
    }

    /* падающая звезда раз в несколько секунд */
    nextShoot -= .016;
    if (nextShoot <= 0 && !shoot) {
      shoot = { x: rnd(W * .1, W * .9), y: rnd(H * .05, H * .35),
                vx: rnd(4, 7) * (Math.random() < .5 ? -1 : 1),
                vy: rnd(2, 4), life: 1 };
      nextShoot = rnd(6, 14);
    }
    if (shoot) {
      shoot.x += shoot.vx; shoot.y += shoot.vy; shoot.life -= .02;
      if (shoot.life <= 0) shoot = null;
      else {
        var g = ctx.createLinearGradient(shoot.x, shoot.y,
          shoot.x - shoot.vx * 12, shoot.y - shoot.vy * 12);
        g.addColorStop(0, 'rgba(125,211,252,' + (.9 * shoot.life) + ')');
        g.addColorStop(1, 'rgba(125,211,252,0)');
        ctx.globalAlpha = 1; ctx.strokeStyle = g; ctx.lineWidth = 1.6;
        ctx.beginPath(); ctx.moveTo(shoot.x, shoot.y);
        ctx.lineTo(shoot.x - shoot.vx * 12, shoot.y - shoot.vy * 12);
        ctx.stroke();
      }
    }
    ctx.globalAlpha = 1;
  }

  document.addEventListener('visibilitychange', function () {
    if (document.hidden) { if (raf) cancelAnimationFrame(raf); raf = null; }
    else if (!raf) frame();
  });
  frame();
})();
