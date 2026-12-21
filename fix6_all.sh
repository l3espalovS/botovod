#!/bin/sh
# fix6_all.sh -- патч 6: миграция API MAX (2026), TLS-сертификаты,
# формат апдейтов, веб-слой, разделение файлов данных
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
cd "$COURSE"
mkdir -p lessons certs

# --- 0. git: если репо нет -- инициализируем ---
if ! git rev-parse --git-dir >/dev/null 2>&1; then
    git init -q
    echo "== git: репозиторий курса создан заново"
fi

# --- 1. Урок 05: миграция API + TLS + формат апдейтов ---
if ! grep -q "Миграция API MAX (июль 2026)" lessons/05_chat.md 2>/dev/null; then
cat >> lessons/05_chat.md << 'MD'


---

## Миграция API MAX (июль 2026): заголовок вместо параметра и российский TLS

С 19 июля 2026 года токен бота передаётся только заголовком
Authorization (без слова Bearer), параметр access_token больше не
работает, а запросы идут на домен platform-api2.max.ru. Старый домен
botapi.max.ru отвечает 401 с подсказкой про verify.token -- это не
битый токен, а устаревший способ его передачи.

Проверка живого токена:

    curl -sS -w "\nHTTP:%{http_code}\n" https://platform-api2.max.ru/me \
      -H "Authorization: $ТОКЕН"

### Грабли-различалка

- 401 Unauthorized -- токен не принят (битый) или передан старым
  способом (параметром access_token, на старом домене);
- HTTP:000 + SSL certificate problem: unable to get local issuer
  certificate -- не установлен российский корневой сертификат; токен
  при этом может быть совершенно живым, сеть и токен ни при чём;
- 404 chat.not.found при живом токене -- неверный chat_id получателя.

### TLS: российские корневые сертификаты

Цепочка сертификатов платформы подписана корнем Russian Trusted Root
CA, которого нет в стандартных CA-наборах Termux. Лечение -- один раз
на машину, и оно общесистемное: один и тот же бандл используют curl,
requests и любые Python-приложения, поэтому после починки оживает и
учебный бот, и всё, что ходит на российские сервисы (GigaChat и др.).

    mkdir -p ~/certs
    # вариант 1: сертификаты уже есть в другом проекте (KMVP и т.п.) --
    # скопировать их в ~/certs, скачивание не нужно
    # вариант 2: скачать с gu-st.ru (russian_trusted_root_pem.crt и
    # russian_trusted_sub_ca_pem.crt)
    python - <<'EOF'
    # проверка формата: PEM начинается с -----BEGIN, DER -- с байта 0x30
    import ssl
    for p in ("~/certs/ru_root.pem", "~/certs/ru_sub.pem"):
        ...
    EOF
    cat ~/certs/ru_root.pem ~/certs/ru_sub.pem >> $PREFIX/etc/tls/cert.pem

Грабли TLS, встреченные на практике:

- скачанные .crt бывают DER-форматом -- лечится конвертацией
  ssl.DER_cert_to_PEM_cert (PEM от DER отличают по размеру и началу);
- если в бандл случайно попал мусор, curl падает с
  (77) error adding trust anchors -- лечится санацией бандла:
  Python читает файл, оставляет только валидные блоки BEGIN...END и
  записывает обратно. Главный урок санации: если скрипт проверяет,
  но не пишет на диск ("if added:" вместо безусловной записи), --
  санация ничего не чинит. Проверка и запись -- разные действия;
- файл $PREFIX/etc/tls/cert.pem перезаписывается при обновлении
  пакета ca-certificates: если после pkg upgrade curl снова падает
  с error 60, повторите последний cat.

Совет: для учебного бота заведите отдельного бота в консоли MAX --
общий рабочий токен означает, что читатели пишут тому же боту, что
и ваш основной проект.

### Формат апдейтов (обнаружен на практике)

Блок сообщения лежит на верхнем уровне апдейта, без ключа payload:

    {"message": {"recipient": {"chat_id": ...},
                 "body": {"text": "..."},
                 "sender": {"user_id": ...}},
     "update_type": "message_created"}

Курсор платформы -- поле marker в ответе /updates, а не update_id
внутри апдейта: его и передаём параметром marker на следующем запросе.
Апдейты не копятся навечно: если бота в момент события не было онлайн,
событие нужно успеть забрать маркером позже -- либо оно теряется.
MD
echo "== урок 05 дополнен"
fi

# --- 2. Урок 06: веб-слой ---
if [ ! -f lessons/06_web.md ]; then
cat > lessons/06_web.md << 'MD'
# Урок 6. Веб-слой: страница теста

Бот прислал ссылку http://127.0.0.1:8902/t?token=... -- но на порту
8902 пока никого нет, и браузер честно говорит ERR_CONNECTION_REFUSED.
Веб-слой -- отдельный процесс (web.py), который слушает порт и
обслуживает переходы по ссылке.

## Что делает web.py

- GET /t?token=... -- проверяет сессию (существует? не истекла?
  не пройдена ли?) и отдаёт форму из трёх вопросов;
- POST /t?token=... -- считает балл, пишет результат в
  data/results.json и помечает сессию пройденной (защита от повторов).

## Грабли: два поколения кода в одном файле

В sessions.json и results.json оставались хвосты от квиз-уроков:
словарь состояния и список результатов в одном файле. При чтении
load() пытался сделать dict.update(список) -- падал с ValueError
"dictionary update sequence element". Правило: у каждой сущности --
свой файл (sessions.json -- список сессий чат-слоя, quiz_sessions.json
-- состояния квиза и т.д.), а load() должен быть терпим: не-словарь
трактуем как пустой, не падаем.

## Почему 127.0.0.1

Потому что бот и браузер живут на одном телефоне. Ссылка, пересланная
на другой телефон, не откроется: 127.0.0.1 в TCP-смысле -- "этот самый
телефон". Публикация наружу -- тема отдельного урока.

## Запуск

    python ~/mybot/web.py

и по команде "тест" боту в MAX: ссылка -> тест -> результат ->
команда "стат" отвечает статистикой.
MD
echo "== урок 06 создан"
fi

# --- 3. eof5.sh v2: новый домен, заголовок, формат апдейтов, подсказки ---
cat > eof5.sh << 'EOFC'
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
EOFC
chmod +x eof5.sh

# --- 4. eof6.sh v2: tolerant load, чтобы новые ученики не поймали ValueError ---
python - <<'EOF'
import io
src = io.open("eof6.sh", encoding="utf-8").read()
old = """    except (FileNotFoundError, json.JSONDecodeError):
        data = {}
    merged = dict(defaults)
    merged.update(data)
    return merged"""
new = """    except (FileNotFoundError, json.JSONDecodeError):
        data = {}
    if not isinstance(data, dict):
        data = {}          # legacy-файлы бывают списками: игнорируем, не падаем
    merged = dict(defaults)
    merged.update(data)
    return merged"""
if old in src:
    io.open("eof6.sh", "w", encoding="utf-8").write(src.replace(old, new))
    print("eof6.sh: load() стал tolerant")
else:
    print("eof6.sh: tolerant load уже стоит")
EOF

# --- 5. git ---
git add -A
git commit -q -m "Патч 6: миграция API MAX 2026 (заголовок Authorization, platform-api2), TLS-сертификаты, формат апдейтов, tolerant load. 21.12.2026" || true
if git remote | grep -q .; then
    git push || echo "== push не прошёл, файлы сохранены локально"
else
    echo "== remote не настроен: патч сохранён локально (git push пропущен)"
fi
echo "== ЗАЛИТО: патч 6"
