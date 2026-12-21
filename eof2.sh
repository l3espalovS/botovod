#!/data/data/com.termux/files/usr/bin/sh
# eof2.sh -- результат урока 02: скелет трёх слоёв (идемпотентно: готовое не трогаем)
mkdir -p ~/mybot/data

[ -f ~/mybot/main.py ] || cat > ~/mybot/main.py <<'M'
# main.py -- чат-слой (скелет, урок 02)
import time
try:
    from bot_secrets import MAX_TOKEN
except ImportError:
    MAX_TOKEN = None

def poll():
    pass  # long-poll реализуем в уроке 5

if __name__ == "__main__":
    print("Чат-слой запущен" + (" (токен есть)" if MAX_TOKEN else " (без токена)"))
    while True:
        poll()
        time.sleep(1)
M

[ -f ~/mybot/web.py ] || cat > ~/mybot/web.py <<'W'
# web.py -- веб-слой (скелет, урок 02)
from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass  # не логируем: в URL бывают токены (урок 4)
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write("Скелет веб-слоя жив".encode("utf-8"))

if __name__ == "__main__":
    print("Скелет веб-слоя: http://127.0.0.1:8080")
    HTTPServer(("127.0.0.1", 8080), H).serve_forever()
W

[ -f ~/mybot/data/tokens.json ] || echo '{}' > ~/mybot/data/tokens.json

echo "eof2: скелет готов в ~/mybot"
echo "проверка слоя 1: python ~/mybot/web.py  -> браузер 127.0.0.1:8080"
echo "проверка слоя 2: python ~/mybot/main.py -> напечатает 'Чат-слой запущен'"
echo "проверка слоя 3: python -m json.tool ~/mybot/data/tokens.json"
