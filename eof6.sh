#!/bin/sh
# eof6.sh -- веб-слой тест-бота: страница теста на порту 8902
set -e
BOT=~/mybot
cd "$BOT"

cat > web.py << 'PY'
#!/usr/bin/env python3
# web.py -- веб-слой тест-бота (урок 6).
# Отдаёт тест по токену из ссылки, пишет результат в data/results.json.
import json, os, tempfile, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs

DIR = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(DIR, "data")
PORT = 8902

QUESTIONS = [
    ("Зачем боту токен в отдельном файле bot_secrets.py?", [
        "Так требует MAX", "Чтобы секрет не попал в git", "Для скорости"]),
    ("Что делает .gitignore в проекте бота?", [
        "Ускоряет git", "Скрывает файлы от git (секреты, data/)", "Чистит кэш"]),
    ("Что вернул сервер при устаревшем способе передачи токена?", [
        "401 Unauthorized", "200 OK", "404 Not Found"]),
]
CORRECT = [1, 1, 0]

def atomic_write(path, obj):
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)

def load(path, defaults):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        data = {}
    if not isinstance(data, dict):
        data = {}          # legacy-файлы бывают списками: игнорируем, не падаем
    merged = dict(defaults)
    merged.update(data)
    return merged

def find_session(token):
    s = load(os.path.join(DATA, "sessions.json"), {"sessions": []})
    now = int(time.time())
    for x in s.get("sessions", []):
        if x.get("token") == token:
            if x.get("expires", 0) < now:
                return None, "expired"
            if x.get("answers"):
                return None, "done"
            return x, None
    return None, "unknown"

def page_form(token, error=""):
    q = ""
    for i, (text, opts) in enumerate(QUESTIONS):
        q += "<p><b>%d. %s</b></p>" % (i + 1, text)
        for j, o in enumerate(opts):
            q += ("<label><input type='radio' name='q%d' value='%d' required> %s</label><br>"
                  % (i, j, o))
    err = ("<p style='color:#c00'>%s</p>" % error) if error else ""
    return ("<html><head><meta charset='utf-8'>"
            "<meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>Тест</title></head>"
            "<body style='font-family:sans-serif;max-width:560px;margin:24px auto'>"
            "%s<form method='post' action='/t?token=%s'>%s"
            "<p><button style='padding:10px 20px'>Отправить</button></p></form>"
            "</body></html>" % (err, token, q))

def page_result(score, total):
    mark = "зачёт" if score == total else "есть ошибки"
    return ("<html><head><meta charset='utf-8'>"
            "<meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>Результат</title></head>"
            "<body style='font-family:sans-serif;max-width:560px;margin:24px auto'>"
            "<h2>Результат: %d из %d — %s</h2>"
            "<p>Статистику бот покажет по команде «стат».</p></body></html>"
            % (score, total, mark))

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, html):
        body = html.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        u = urlparse(self.path)
        if u.path == "/t":
            token = (parse_qs(u.query).get("token") or [""])[0]
            sess, why = find_session(token)
            if sess is None:
                msgs = {"expired": "Ссылка истекла. Попросите новую командой «тест».",
                        "done": "Этот тест уже пройден.",
                        "unknown": "Ссылка недействительна."}
                self._send(404 if why == "unknown" else 200, page_form(token, msgs[why]))
            else:
                self._send(200, page_form(token))
        else:
            self._send(404, "<h2>404</h2>")

    def do_POST(self):
        u = urlparse(self.path)
        if u.path != "/t":
            self._send(404, "<h2>404</h2>")
            return
        token = (parse_qs(u.query).get("token") or [""])[0]
        sess, why = find_session(token)
        if sess is None:
            self._send(404, "<h2>Ссылка недействительна</h2>")
            return
        n = int(self.headers.get("Content-Length", 0))
        form = parse_qs(self.rfile.read(n).decode("utf-8"))
        answers = []
        for i in range(len(QUESTIONS)):
            try:
                answers.append(int((form.get("q%d" % i) or ["-1"])[0]))
            except ValueError:
                answers.append(-1)
        score = sum(1 for a, c in zip(answers, CORRECT) if a == c) / float(len(QUESTIONS))
        r = load(os.path.join(DATA, "results.json"), {"results": []})
        r["results"].append({"user_id": sess.get("user_id"), "token": token,
                             "answers": answers, "score": score,
                             "when": int(time.time())})
        atomic_write(os.path.join(DATA, "results.json"), r)
        s = load(os.path.join(DATA, "sessions.json"), {"sessions": []})
        for x in s.get("sessions", []):
            if x.get("token") == token:
                x["answers"] = answers
        atomic_write(os.path.join(DATA, "sessions.json"), s)
        self._send(200, page_result(int(round(score * len(QUESTIONS))), len(QUESTIONS)))

if __name__ == "__main__":
    os.makedirs(DATA, exist_ok=True)
    print("Веб-слой теста: http://127.0.0.1:%d -- жду переход по ссылке" % PORT)
    HTTPServer(("127.0.0.1", PORT), H).serve_forever()
PY

python -m py_compile web.py && echo "eof6: web.py синтаксис OK"

git add -A
git commit -m "Урок 6: веб-слой тест-бота -- страница теста, результаты, защита от повторов" || true
git push
echo "eof6: готово."
