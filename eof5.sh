#!/bin/sh
# eof5.sh -- каркас чат-слоя для ~/mybot (v2: миграция API MAX 2026)
set -e
BOT=~/mybot
mkdir -p "$BOT/data"
cd "$BOT"

if [ ! -f bot_secrets.py.example ]; then
cat > bot_secrets.py.example << 'PY'
# Скопируйте в bot_secrets.py и вставьте свой токен:
#   cp bot_secrets.py.example bot_secrets.py
MAX_TOKEN = "ВСТАВЬТЕ_СЮДА_ТОКЕН_БОТА_MAX"
PY
fi

touch .gitignore
grep -q "bot_secrets.py" .gitignore || echo "bot_secrets.py" >> .gitignore
grep -q "data/" .gitignore || echo "data/" >> .gitignore

[ -f main.py ] && cp main.py main.py.bak

cat > main.py << 'PY'
#!/usr/bin/env python3
# main.py -- чат-слой тест-бота (урок 5).
# Миграция API MAX (июль 2026): домен platform-api2.max.ru,
# токен передаётся заголовком Authorization (без Bearer).
# Формат апдейтов: сообщение в u["message"], курсор -- marker.
import json, os, secrets, sys, tempfile, time
import urllib.request, urllib.error

DIR = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(DIR, "data")
API = "https://platform-api2.max.ru"

try:
    from bot_secrets import MAX_TOKEN
except ImportError:
    MAX_TOKEN = None

def atomic_write(path, obj):
    d = os.path.dirname(path)
    os.makedirs(d, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=d, suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, indent=2)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.remove(tmp)
        raise

def load(path, defaults):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        data = {}
    if not isinstance(data, dict):
        data = {}
    merged = dict(defaults)
    merged.update(data)
    return merged

def api(path):
    req = urllib.request.Request(API + path,
                                 headers={"Authorization": MAX_TOKEN})
    with urllib.request.urlopen(req, timeout=40) as r:
        return json.loads(r.read().decode())

def send(chat_id, text):
    body = json.dumps({"text": text}).encode("utf-8")
    req = urllib.request.Request(
        "%s/messages?chat_id=%s" % (API, chat_id),
        data=body, method="POST",
        headers={"Content-Type": "application/json",
                 "Authorization": MAX_TOKEN})
    urllib.request.urlopen(req, timeout=20)

def cmd_test(user_id, chat_id):
    token = secrets.token_hex(8)
    path = os.path.join(DATA, "sessions.json")
    s = load(path, {"sessions": []})
    s["sessions"].append({
        "token": token, "user_id": user_id, "chat_id": chat_id,
        "created": int(time.time()), "expires": int(time.time()) + 86400,
        "answers": {}})
    atomic_write(path, s)
    send(chat_id, "Ссылка на тест (живёт 24 часа):\n"
        "http://127.0.0.1:8902/t?token=" + token)

def cmd_stat(chat_id):
    path = os.path.join(DATA, "results.json")
    r = load(path, {"results": []})
    rows = r.get("results", [])
    if not rows:
        send(chat_id, "Пока ни одного прохождения.")
        return
    scores = [x.get("score") for x in rows
              if isinstance(x.get("score"), (int, float))]
    avg = ("%.0f%%" % (100.0 * sum(scores) / len(scores))) if scores else "--"
    send(chat_id, "Тестов пройдено: %d, средний балл: %s" % (len(rows), avg))

def handle(msg):
    user_id = msg.get("sender", {}).get("user_id")
    chat_id = msg.get("recipient", {}).get("chat_id")
    text = (msg.get("body", {}).get("text") or "").strip().lower()
    if not (user_id and chat_id):
        return
    if text in ("тест", "/тест", "test"):
        cmd_test(user_id, chat_id)
    elif text in ("стат", "/стат", "статистика"):
        cmd_stat(chat_id)
    elif text in ("помощь", "/помощь", "/help", "start", "/start"):
        send(chat_id, "Команды: тест -- получить ссылку, стат -- статистика.")

def loop():
    marker = ""
    while True:
        try:
            url = "/updates?timeout=30"
            if marker:
                url += "&marker=" + str(marker)
            data = api(url)
            marker = data.get("marker", marker)
            for u in data.get("updates", []):
                if u.get("update_type") == "message_created":
                    try:
                        handle(u.get("message", {}))
                    except Exception as e:
                        print("ошибка обработки:", repr(e))
            time.sleep(1)
        except Exception as e:
            print("нет связи, ждём:", repr(e))
            time.sleep(5)

def cert_hint():
    print("Ошибка сертификата TLS: платформа MAX использует российский")
    print("корневой сертификат, его нет в CA-наборе Termux. Если корни")
    print("уже есть в другом проекте -- скопируйте их в ~/certs и допишите:")
    print("  cat ~/certs/ru_root.pem ~/certs/ru_sub.pem "
          ">> $PREFIX/etc/tls/cert.pem")
    print("Подробности и различалка ошибок -- урок 5, «Миграция API».")

if not MAX_TOKEN or "ВСТАВЬТЕ" in MAX_TOKEN:
    print("Токена нет: скопируйте bot_secrets.py.example в bot_secrets.py")
    print("и вставьте токен бота MAX. Холостой запуск завершён (код 0).")
    sys.exit(0)

if __name__ == "__main__":
    try:
        me = api("/me")
    except urllib.error.URLError as e:
        if "CERTIFICATE" in repr(e).upper() or "SSL" in repr(e).upper():
            cert_hint()
        else:
            print("нет связи:", repr(e))
        sys.exit(1)
    print("Бот:", me.get("name", "?"), "-- long-poll запущен")
    loop()
PY

python -m py_compile main.py && echo "eof5: main.py синтаксис OK"
echo "eof5: готово."
echo "eof5: cp bot_secrets.py.example bot_secrets.py -- вставьте токен, затем python main.py"
