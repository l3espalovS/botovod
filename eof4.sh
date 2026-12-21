#!/data/data/com.termux/files/usr/bin/sh
# eof4.sh -- результат урока 04: работающий веб-слой + тестовая сессия
mkdir -p ~/mybot
cd ~/mybot || exit 1

# демо-вопросы, если config.json пуст
python - <<'PYD'
import json, os
d = os.path.join(os.path.expanduser("~"), "mybot", "data")
p = os.path.join(d, "config.json")
cfg = {}
try:
    with open(p, encoding="utf-8") as f:
        cfg = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    pass
if not cfg.get("questions"):
    cfg["questions"] = [
        {"text": "Какой язык мы изучаем?", "options": ["Python", "C++", "Кобол"]},
        {"text": "Что делает os.replace()?", "options": ["Атомарно заменяет файл", "Удаляет файл", "Копирует файл"]},
        {"text": "Сколько живёт токен сессии?", "options": ["Сутки", "Час", "Год"]},
    ]
    os.makedirs(d, exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        json.dump(cfg, f, ensure_ascii=False, indent=2)
    print("eof4: в config.json добавлены демо-вопросы")
else:
    print("eof4: вопросы в config.json уже есть -- не трогаю")
PYD

cat > web.py <<'PYW'
#!/usr/bin/env python3
# web.py -- веб-слой тест-бота (порт 8902). Результат урока 04.
import http.server, os, json, time, tempfile
from urllib.parse import urlparse, parse_qs

BASE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(BASE, "data")
PORT = 8902
LIFE = 86400  # сутки

def jload(name, default):
    try:
        with open(os.path.join(DATA, name), encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        return default

def jsave(name, obj):
    os.makedirs(DATA, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=DATA, suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, indent=2)
        os.replace(tmp, os.path.join(DATA, name))
    except BaseException:
        if os.path.exists(tmp):
            os.remove(tmp)
        raise

def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass  # токены не должны попадать в журнал

    def do_GET(self):
        try:
            self.route()
        except BrokenPipeError:
            pass

    def page(self, body):
        b = ("<!doctype html><html lang='ru'><head><meta charset='utf-8'>"
             "<meta name='viewport' content='width=device-width, initial-scale=1'>"
             "<title>Тест</title></head><body><main>"
             + body + "</main></body></html>").encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def redirect(self, loc):
        self.send_response(302)  # редирект обязан быть 302, не 200
        self.send_header("Location", loc)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def stale(self):
        self.page("<h1>Ссылка устарела</h1>"
                  "<p>Сессия не найдена или старше суток. "
                  "Попросите новую ссылку в чате.</p>")

    def route(self):
        u = urlparse(self.path)
        q = parse_qs(u.query)
        token = (q.get("token") or [""])[0]
        ans = (q.get("a") or [None])[0]

        if u.path == "/finish":
            s = jload("sessions.json", {}).get(token)
            if not s or time.time() - s.get("started", 0) > LIFE:
                return self.stale()
            res = jload("results.json", [])
            mine = [r for r in res if r.get("token") == token]
            self.page("<h1>Тест пройден!</h1>"
                      "<p>Ответов записано: %d.</p>"
                      "<p>Подсчёт баллов появится в уроке 6.</p>" % len(mine))
            return

        sessions = jload("sessions.json", {})
        s = sessions.get(token)
        if not s or time.time() - s.get("started", 0) > LIFE:
            return self.stale()

        qs = jload("config.json", {}).get("questions", [])
        pos = s.get("pos", 0)

        if ans is not None and pos < len(qs):
            res = jload("results.json", [])
            res.append({"token": token, "user_id": s.get("user_id"),
                        "q": pos, "a": int(ans) if str(ans).isdigit() else -1,
                        "ts": time.time()})
            jsave("results.json", res)
            s["pos"] = pos + 1
            jsave("sessions.json", sessions)
            return self.redirect("/t?token=" + token)

        if pos >= len(qs):
            return self.redirect("/finish?token=" + token)

        qq = qs[pos]
        items = "".join(
            "<li><a href='/t?token=%s&a=%d'>%s</a></li>"
            % (token, i, esc(o))
            for i, o in enumerate(qq.get("options", [])))
        self.page("<p>Вопрос %d из %d</p><h2>%s</h2><ul>%s</ul>"
                  % (pos + 1, len(qs), esc(qq.get("text", "?")), items))

def run():
    srv = http.server.ThreadingHTTPServer(("0.0.0.0", PORT), H)
    print("Веб-слой: http://0.0.0.0:%d" % PORT)
    srv.serve_forever()

if __name__ == "__main__":
    run()
PYW

cat > mk_session.py <<'MKS'
#!/usr/bin/env python3
# mk_session.py -- создаёт тестовую сессию и печатает ссылку
import json, os, secrets, time

BASE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(BASE, "data")
os.makedirs(DATA, exist_ok=True)

p = os.path.join(DATA, "sessions.json")
try:
    with open(p, encoding="utf-8") as f:
        sessions = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    sessions = {}

token = secrets.token_hex(4)  # 8 символов, как в уроке
sessions[token] = {"user_id": 1, "name": "Тест", "quiz_id": "demo",
                   "pos": 0, "started": time.time()}
with open(p, "w", encoding="utf-8") as f:
    json.dump(sessions, f, ensure_ascii=False, indent=2)
print("Сессия создана. Открой в браузере:")
print("http://127.0.0.1:8902/t?token=" + token)
MKS

python -m py_compile web.py mk_session.py \
  && echo "eof4: web.py и mk_session.py готовы" \
  && echo "eof4: дальше -- python web.py (окно 1), python mk_session.py (окно 2), ссылка в браузере"
