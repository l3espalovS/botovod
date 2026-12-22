#!/data/data/com.termux/files/usr/bin/sh
# eof19.sh -- полный перенос NOVA UI v2 + анимированный звёздный фон (canvas)
# Идемпотентный. Бэкапы: courseweb.py.bak19, static/style.css.bak19
set -e
cd "$(dirname "$0")"

[ -f courseweb.py ] || { echo "!! нет courseweb.py -- запускай из корня курса"; exit 1; }
[ -f static/style.css ] || { echo "!! нет static/style.css"; exit 1; }
cp -n courseweb.py courseweb.py.bak19
cp -n static/style.css static/style.css.bak19

# --- 1. звёздный фон ---
mkdir -p static/js
cat > static/js/starfield.js << 'JSEOF'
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
JSEOF

# --- 2. courseweb.py: подключить скрипт + CSP ---
python - <<'PYEOF'
import io
p = "courseweb.py"
src = io.open(p, encoding="utf-8").read()
msgs = []
SCRIPT = '<script src="/static/js/starfield.js" defer></script>'
if "starfield.js" not in src:
    if "</body>" in src:
        src = src.replace("</body>", SCRIPT + "</body>")
        msgs.append("script подключён в шаблоны courseweb.py")
    else:
        print("!! не нашёл </body> в courseweb.py -- подключи script руками")
i = src.find("Content-Security-Policy")
if i >= 0 and "script-src" not in src[i:i+400]:
    q = src.find('"', i + len("Content-Security-Policy") + 1)
    if q > 0:
        src = src[:q+1] + "script-src 'self'; " + src[q+1:]
        msgs.append("в CSP добавлен script-src 'self'")
if msgs:
    io.open(p, "w", encoding="utf-8").write(src)
    for m in msgs: print("== " + m)
else:
    print("== courseweb.py уже настроен")
PYEOF

# --- 3. style.css: свежий блок NOVA (замена старого, если eof18 ставил) ---
python - <<'PYEOF'
import io
p = "static/style.css"
src = io.open(p, encoding="utf-8").read()
MARK = "/* NOVA-IMPORT-L3OT */"
if MARK in src:
    src = src[:src.index(MARK)].rstrip() + "\n"
nova = """/* NOVA-IMPORT-L3OT: NOVA UI v2 -- полный перенос стиля сайта */
:root{
 --bg-0:#050510;--neon:#00e5ff;--neon-2:#22d3ee;--violet:#8b5cf6;
 --txt:#e8f6ff;--txt-dim:#8fa3b8;--glass:rgba(255,255,255,.055);
 --line:rgba(0,229,255,.22);--line-dim:rgba(0,229,255,.1);
 --glow:0 0 20px rgba(0,229,255,.4);--radius:18px;
 --bg:#050510;--panel:rgba(255,255,255,.055);--fg:#e8f6ff;--dim:#8fa3b8;
 --acc:#00e5ff;--acc2:#22d3ee;
}
html,body{margin:0;padding:0;background:#050510;color:var(--txt);
 font-family:"Segoe UI",system-ui,-apple-system,sans-serif;line-height:1.55}
::selection{background:rgba(0,229,255,.35);color:#fff}
::-webkit-scrollbar{width:6px}
::-webkit-scrollbar-track{background:rgba(0,229,255,.05)}
::-webkit-scrollbar-thumb{background:rgba(0,229,255,.35);border-radius:3px}
body{background:
 radial-gradient(ellipse 90% 60% at 75% -10%,rgba(0,120,220,.20),transparent 60%),
 radial-gradient(ellipse 70% 50% at 5% 105%,rgba(90,60,220,.14),transparent 55%),
 #050510;overflow-x:hidden;min-height:100vh}
body::before{content:"";position:fixed;inset:0;z-index:-2;pointer-events:none;
 background-image:
  linear-gradient(rgba(0,229,255,.045) 1px,transparent 1px),
  linear-gradient(90deg,rgba(0,229,255,.045) 1px,transparent 1px);
 background-size:52px 52px;
 mask-image:radial-gradient(ellipse 85% 65% at 50% 115%,#000,transparent 72%);
 -webkit-mask-image:radial-gradient(ellipse 85% 65% at 50% 115%,#000,transparent 72%)}
body::after{content:"";position:fixed;inset:0;z-index:999;pointer-events:none;
 background:repeating-linear-gradient(0deg,transparent 0 3px,rgba(0,229,255,.018) 3px 4px)}
h1,h2,.ttl,.logo{background:linear-gradient(90deg,#00e5ff,#8b5cf6,#22d3ee,#00e5ff);
 background-size:300% 100%;-webkit-background-clip:text;background-clip:text;
 color:transparent;animation:holo-shift 7s linear infinite}
@keyframes holo-shift{to{background-position:300% 0}}
header{position:sticky;top:0;z-index:50;background:rgba(5,5,16,.72);
 backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px);
 border-bottom:1px solid var(--line-dim)}
.card,.glass{position:relative;color:var(--txt);
 background:linear-gradient(135deg,rgba(0,229,255,.05),transparent 45%),var(--glass);
 border:1px solid var(--line-dim);border-radius:var(--radius);
 backdrop-filter:blur(14px) saturate(1.2);-webkit-backdrop-filter:blur(14px) saturate(1.2);
 box-shadow:0 0 22px rgba(0,229,255,.06),inset 0 0 26px rgba(0,229,255,.03);
 transition:box-shadow .3s,transform .3s,border-color .3s;
 animation:nova-in .55s ease both}
.card:hover,.glass:hover{border-color:var(--line);
 box-shadow:var(--glow),inset 0 0 26px rgba(0,229,255,.05);transform:translateY(-4px)}
@keyframes nova-in{from{opacity:0;transform:translateY(18px)}to{opacity:1;transform:none}}
button,.btn,input[type=submit]{display:inline-block;padding:12px 26px;border:0;
 border-radius:999px;font-weight:700;font-size:1rem;font-family:inherit;cursor:pointer;
 background:linear-gradient(135deg,var(--neon),var(--neon-2));color:#050510;
 box-shadow:var(--glow);transition:box-shadow .3s,filter .3s,transform .15s}
button:hover,.btn:hover,input[type=submit]:hover{box-shadow:0 0 40px rgba(0,229,255,.6);filter:brightness(1.1)}
button:active,.btn:active,input[type=submit]:active{transform:scale(.97)}
h3,h4{color:var(--txt)}
a{color:var(--neon-2)}
main,article,.content,p,li,td,th{color:var(--txt)}
.dim,.muted,.small,footer,.foot{color:var(--txt-dim)}
.foot{border-top:1px solid var(--line-dim)}
code,pre{background:rgba(0,229,255,.08);color:var(--neon-2);
 border:1px solid var(--line-dim);border-radius:6px}
pre{padding:12px;overflow:auto}
blockquote{border-left:3px solid var(--neon);margin:14px 0;padding:4px 16px;
 background:rgba(0,229,255,.05);border-radius:0 10px 10px 0}
table{border-collapse:collapse}
table td,table th{border:1px solid var(--line-dim);padding:6px 10px}
input,textarea,select{background:rgba(5,5,16,.7);color:var(--txt);
 border:1px solid var(--line-dim);border-radius:10px;padding:12px 14px;
 transition:border-color .2s,box-shadow .2s}
input:focus,textarea:focus,select:focus{outline:none;border-color:var(--neon);
 box-shadow:0 0 12px rgba(0,229,255,.35)}
.pbf,.progress{background:linear-gradient(90deg,var(--neon),#3b82f6);
 box-shadow:0 0 12px rgba(0,229,255,.55)}
.thb{display:none}
html[data-theme="light"] *,html.light *{color:var(--txt)!important}
html[data-theme="light"] body,html.light body{background:
 radial-gradient(ellipse 90% 60% at 75% -10%,rgba(0,120,220,.20),transparent 60%),
 radial-gradient(ellipse 70% 50% at 5% 105%,rgba(90,60,220,.14),transparent 55%),
 #050510}
@media (prefers-reduced-motion:reduce){
 *,*::before,*::after{animation:none!important;transition:none!important}}
"""
io.open(p, "w", encoding="utf-8").write(src + "\n" + nova)
print("== стиль NOVA UI v2 обновлён в static/style.css")
PYEOF

sh stop.sh 2>/dev/null || true
sh start.sh

git add -A
if git diff --cached --quiet; then :; else
    git commit -q -m "eof19: NOVA UI v2 + анимированный звёздный фон в интерфейсе курса. 22.12.2026"
    git push 2>/dev/null || echo "== push не прошёл, сохранено локально"
fi
echo "== ГОТОВО. Открой http://127.0.0.1:8910 и обнови страницу (пальцем вытянуть, или Ctrl+F5)"
