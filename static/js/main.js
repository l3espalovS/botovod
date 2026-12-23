(function () {
  'use strict';
  var reduce = window.matchMedia &&
      matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------- светлая тема удалена: гасим всё, что могло остаться ---------- */
  try {
    document.body.classList.remove('light');
    Object.keys(localStorage).forEach(function (k) {
      if (/theme/i.test(k)) localStorage.removeItem(k);
    });
  } catch (e) {}
  window.toggleTheme = function () {}; /* старый вызов из app.js безопасен */

  /* ---------- анимированный логотип: вращающееся кольцо ⌬ ---------- */
  function drawLogo(cv, t) {
    var ctx = cv.getContext('2d');
    if (!ctx) return;
    var w = cv.width, h = cv.height;
    ctx.clearRect(0, 0, w, h);
    var R = Math.min(w, h) * 0.36;
    ctx.save();
    ctx.translate(w / 2, h / 2);
    ctx.rotate(t);
    ctx.lineWidth = Math.max(1.4, w * 0.05);
    ctx.strokeStyle = '#00E5FF';
    ctx.shadowColor = 'rgba(0,229,255,.85)';
    ctx.shadowBlur = w * 0.22;
    ctx.beginPath();
    for (var i = 0; i < 6; i++) {
      var a = Math.PI / 6 + i * Math.PI / 3;
      var x = Math.cos(a) * R, y = Math.sin(a) * R;
      if (i) ctx.lineTo(x, y); else ctx.moveTo(x, y);
    }
    ctx.closePath(); ctx.stroke();
    ctx.beginPath();
    ctx.arc(0, 0, R * (0.5 + 0.07 * Math.sin(t * 2)), 0, 6.283);
    ctx.strokeStyle = '#8B5CF6';
    ctx.shadowColor = 'rgba(139,92,246,.9)';
    ctx.stroke();
    ctx.restore();
  }

  var logos = [].slice.call(document.querySelectorAll('canvas.lgo'));
  if (logos.length) {
    if (reduce) {
      logos.forEach(function (cv) { drawLogo(cv, 0.5); });
    } else {
      (function loop() {
        var t = performance.now() / 1000;
        logos.forEach(function (cv) { drawLogo(cv, t * 0.8); });
        requestAnimationFrame(loop);
      })();
    }
  }

  /* ---------- плавное появление блоков ---------- */
  var els = [].slice.call(document.querySelectorAll('main > *, main .card'));
  if (els.length && !reduce) {
    els.forEach(function (el) { el.classList.add('rv'); });
    if ('IntersectionObserver' in window) {
      var io = new IntersectionObserver(function (es) {
        es.forEach(function (e) {
          if (e.isIntersecting) {
            e.target.classList.add('in');
            io.unobserve(e.target);
          }
        });
      }, { threshold: 0.08 });
      els.forEach(function (el) { io.observe(el); });
    } else {
      els.forEach(function (el) { el.classList.add('in'); });
    }
  }

  /* ---------- typewriter на главной ---------- */
  var tw = document.getElementById('typewriter');
  if (tw) {
    var phrases = [
      'l3otschool: создавай ботов не кодом, а диалогом с ИИ.',
      '16 уроков: от терминала до работающего бота на MAX.',
      'Каждый урок завершается eof-скриптом — одна команда, все файлы.'
    ];
    var pi = 0, ci = 0, del = false;
    if (reduce) { tw.textContent = phrases[0]; }
    else {
      (function tick() {
        var t = phrases[pi];
        tw.textContent = t.slice(0, ci);
        var pause = 45;
        if (!del) { ci++; if (ci > t.length) { del = true; pause = 1800; } }
        else { ci--; if (ci === 0) { del = false; pi = (pi + 1) % phrases.length; pause = 350; } }
        setTimeout(tick, pause);
      })();
    }
  }
})();
