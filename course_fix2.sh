#!/data/data/com.termux/files/usr/bin/sh
# course_fix2.sh -- дополнение урока 02: мелочи-практика + eof-скрипт
cd "$(dirname "$0")"

# ---------- мелочи в урок 02 (один раз) ----------
if ! grep -q "Мелочи, которые сэкономят вам час" lessons/02_anatomy.md 2>/dev/null; then
cat >> lessons/02_anatomy.md <<'EOF_MELOCHI2'

## Мелочи, которые сэкономят вам час

### Как найти точку входа и маршруты в courseweb.py

Открывать 500 строк глазами -- долго. Две команды находят всё нужное:

```bash
grep -n "HTTPServer\|serve_forever\|__main__" courseweb.py   # точка входа
grep -n "path ==\|startswith(\"/\|def do_GET\|def do_POST" courseweb.py  # маршруты
```

`grep -n` печатает номера строк: в редакторе открываете строку сразу
(`less +123 courseweb.py`). Это же -- привычка для любого чужого кода:
сначала карта (`grep`), потом чтение.

### Проверка веб-слоя без бота

Правило трёх проверок проверяем руками:

```bash
python courseweb.py          # запустили
# браузер: http://127.0.0.1:8000  -- страница открывается? веб жив
curl -s http://127.0.0.1:8000/ | head -5   # то же из консоли
```

Если страница не открылась, а python молчит -- смотрим порт:

```bash
grep -n "PORT\|port" courseweb.py | head -5
```

Занятый порт -- самая частая причина «сервис не стартует»: прошлый
экземпляр не остановили. Лечится `sh stop.sh` или смена порта.

### Проверка файлов данных без бота и веба

JSON, в который успели попасть опечатки, валит весь слой. Проверка
одной строкой:

```bash
python -m json.tool data/tokens.json > /dev/null && echo OK
```

«OK» -- файл валиден. Пустой словарь `{}` -- тоже валидный файл: не
оставляйте файлы данных нулевой длины, python на пустом файле падает.

### Проверка чат-слоя отдельно

Скелет `main.py` из урока ещё не пишет сообщений, но связь с MAX можно
проверить уже сейчас -- одним запросом «кто я»:

```bash
curl -s "https://botapi.max.ru/me?access_token=$BOT_TOKEN" | head -3
```

Ответ с полями бота -- токен жив, сеть доходит. Ошибка 401 -- токен
неверный или записан с лишним пробелом. Это диагностика без единой
строки своего кода.

### Структура папки проекта

К концу курса папка должна выглядеть так -- заведите её сразу:

```
mybot/
  main.py        # чат-слой
  web.py         # веб-слой
  bot_config.py  # секреты (в git не попадает)
  data/
    tokens.json
    results.json
    sessions.json
```

EOF_MELOCHI2
echo "== 'мелочи' дописаны в урок 02"
fi

# ---------- eof урока 02 ----------
if ! grep -q "EOF УРОКА" lessons/02_anatomy.md 2>/dev/null; then
cat >> lessons/02_anatomy.md <<'EOF_EOF2'

## EOF урока: скрипт `eof2.sh`

Создаёт скелет проекта из урока -- три слоя, каждый в своём файле.
Склейте блок в файл `eof2.sh` и запустите `sh eof2.sh`:

```bash
#!/data/data/com.termux/files/usr/bin/sh
# eof2.sh -- результат урока 02: скелет трёх слоёв
mkdir -p ~/mybot/data

cat > ~/mybot/main.py <<'M'
# main.py -- чат-слой (скелет, урок 02)
import json, time, urllib.request
from bot_config import BOT_TOKEN

API = "https://botapi.max.ru"

def send_to_max(text, to):
    # урок интеграции: to = {"user_id": N} или {"chat_id": N}
    print("[чат-слой]", text)

def poll():
    # получаем обновления long-poll -- реализуем в уроке про MAX API
    pass

if __name__ == "__main__":
    print("Чат-слой запущен")
    while True:
        poll()
        time.sleep(1)
M

cat > ~/mybot/web.py <<'W'
# web.py -- веб-слой (скелет, урок 02)
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write("<h1>Веб-слой жив</h1>".encode("utf-8"))

if __name__ == "__main__":
    print("Веб-слой на http://127.0.0.1:8080")
    ThreadingHTTPServer(("127.0.0.1", 8080), Handler).serve_forever()
W

cat > ~/mybot/data/tokens.json <<'J'
{}
J
cp ~/mybot/data/tokens.json ~/mybot/data/results.json
cp ~/mybot/data/tokens.json ~/mybot/data/sessions.json

echo "eof2: скелет готов в ~/mybot"
echo "проверка слоя 1: python ~/mybot/web.py  -> браузер 127.0.0.1:8080"
echo "проверка слоя 2: python ~/mybot/main.py -> напечатает 'Чат-слой запущен'"
echo "проверка слоя 3: python -m json.tool ~/mybot/data/tokens.json"
```

EOF_EOF2
echo "== eof-скрипт дописан в урок 02"
fi

sh course_push.sh
