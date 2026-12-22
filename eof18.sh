#!/data/data/com.termux/files/usr/bin/sh
# eof18.sh -- полный перенос стиля сайта NOVA UI v2 в веб-интерфейс курса
# Идемпотентный. Бэкап: static/style.css.bak18
set -e
cd "$(dirname "$0")"

[ -f static/style.css ] || { echo "!! нет static/style.css -- запускай из корня курса"; exit 1; }
cp -n static/style.css static/style.css.bak18

python - <<'PYEOF'
import io
p = "static/style.css"
src = io.open(p, encoding="utf-8").read()
MARK = "/* NOVA-IMPORT-L3OT */"
if MARK in src:
    print("== стиль NOVA уже перенесён, изменения не нужны")
else:
    nova = """
/* NOVA-IMPORT-L3OT: полный перенос стиля сайта NOVA UI v2 */
:root{
 --bg-0:#050510;--bg-1:#080a15;--neon:#00e5ff;--neon-2:#22d3ee;--violet:#8b5cf6;
 --txt:#e8f6ff;--txt-dim:#8fa3b8;--glass:rgba(255,255,255,.055);
 --line:rgba(0,229,255,.22);--line-dim:rgba(0,229,255,.1);
 --glow:0 0 20px rgba(0,229,255,.4);--radius:18px;
 --bg:#050510;--panel:rgba(255,255,255,.055);--fg:#e8f6ff;--dim:#8fa3b8;
 --acc:#00e5ff;--acc2:#22d3ee;
}
html,body{margin:0;padding:0;background:var(--bg-0);color:var(--txt);
 font-family:"Segoe UI",system-ui,-apple-system,sans-serif;line-height:1.55}
::selection{background:rgba(0,229,255,.35);color:#fff}
::-webkit-scrollbar{width:6px}
::-webkit-scrollbar-track{background:rgba(0,229,255,.05)}
::-webkit-scrollbar-thumb{background:rgba(0,229,255,.35);border-radius:3px}
body{background:
 radial-gradient(ellipse 90% 60% at 75% -10%,rgba(0,120,220,.20),transparent 60%),
 radial-gradient(ellipse 70% 50% at 5% 105%,rgba(90,60,220,.14),transparent 55%),
 var(--bg-0);overflow-x:hidden;min-height:100vh}
/* перспективная сетка-горизонт */
body::before{content:"";position:fixed;inset:0;z-index:-2;pointer-events:none;
 background-image:
  linear-gradient(rgba(0,229,255,.045) 1px,transparent 1px),
  linear-gradient(90deg,rgba(0,229,255,.045) 1px,transparent 1px);
 background-size:52px 52px;
 mask-image:radial-gradient(ellipse 85% 65% at 50% 115%,#000,transparent 72%);
 -webkit-mask-image:radial-gradient(ellipse 85% 65% at 50% 115%,#000,transparent 72%)}
/* сканлайны поверх всего */
body::after{content:"";position:fixed;inset:0;z-index:999;pointer-events:none;
 background:repeating-linear-gradient(0deg,transparent 0 3px,rgba(0,229,255,.018) 3px 4px)}
/* голографический текст заголовков и логотипа */
h1,.ttl,.logo{background:linear-gradient(90deg,#00e5ff,#8b5cf6,#22d3ee,#00e5ff);
 background-size:300% 100%;-webkit-background-clip:text;background-clip:text;
 color:transparent;animation:holo-shift 7s linear infinite}
@keyframes holo-shift{to{background-position:300% 0}}
/* стеклянная шапка */
header{position:sticky;top:0;z-index:50;background:rgba(5,5,16,.72);
 backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px);
 border-bottom:1px solid var(--line-dim)}
/* glass-карточки с парением */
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
/* неоновые кнопки */
button,.btn,a.btn,input[type=submit]{
 display:inline-block;padding:12px 26px;border:0;border-radius:999px;
 font-weight:700;font-size:1rem;font-family:inherit;cursor:pointer;text-decoration:none;
 background:linear-gradient(135deg,var(--neon),var(--neon-2));color:var(--bg-0);
 box-shadow:var(--glow);transition:box-shadow .3s,filter .3s,transform .15s}
button:hover,.btn:hover,a.btn:hover{box-shadow:0 0 40px rgba(0,229,255,.6);filter:brightness(1.1)}
button:active,.btn:active{transform:scale(.97)}
/* текст, ссылки, код */
h2,h3,h4{color:var(--txt)}
a{color:var(--neon-2)}
.dim,.muted,.small,footer,.foot{color:var(--txt-dim)}
.foot{border-top:1px solid var(--line-dim)}
code,pre{background:rgba(0,229,255,.08);color:var(--neon-2);
 border:1px solid var(--line-dim);border-radius:6px}
pre{padding:12px;overflow:auto}
/* поля ввода */
input,textarea,select{background:rgba(5,5,16,.7);color:var(--txt);
 border:1px solid var(--line-dim);border-radius:10px;padding:12px 14px;
 transition:border-color .2s,box-shadow .2s}
input:focus,textarea:focus,select:focus{outline:none;border-color:var(--neon);
 box-shadow:0 0 12px rgba(0,229,255,.35)}
/* прогресс-бар и переключатель темы */
.pbf,.progress{background:linear-gradient(90deg,var(--neon),#3b82f6);
 box-shadow:0 0 12px rgba(0,229,255,.55)}
.thb{display:none}
/* тема не переключается: курс всегда в космосе */
html[data-theme="light"] body,html.light body{background:
 radial-gradient(ellipse 90% 60% at 75% -10%,rgba(0,120,220,.20),transparent 60%),
 radial-gradient(ellipse 70% 50% at 5% 105%,rgba(90,60,220,.14),transparent 55%),
 var(--bg-0)}
html[data-theme="light"] body,html.light body{color:var(--txt)}
@media (prefers-reduced-motion:reduce){
 *,*::before,*::after{animation:none!important;transition:none!important}}
"""
    io.open(p, "w", encoding="utf-8").write(src + nova)
    print("== NOVA UI перенесён: блок NOVA-IMPORT-L3OT в конце static/style.css")
PYEOF

sh stop.sh 2>/dev/null || true
sh start.sh

git add -A
if git diff --cached --quiet; then :; else
    git commit -q -m "eof18: перенос стиля сайта NOVA UI v2 в интерфейс курса. 22.12.2026"
    git push 2>/dev/null || echo "== push не прошёл, сохранено локально"
fi
echo "== ГОТОВО. Открой http://127.0.0.1:8910 и обнови страницу"
