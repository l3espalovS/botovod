#!/bin/sh
# patch_content.sh -- доработки содержания по ревизии snapshot-10
set -e
cd "$(dirname "$0")"

# --- 1) git-гигиена: туннель-адрес и мусор уходят из git (с диска не удаляем) ---
git rm -r -q --cached tunnel.url 2>/dev/null || true
git rm -r -q --cached data/course.log data/courseweb.pid 2>/dev/null || true
git rm -r -q --cached __pycache__ 2>/dev/null || true
python - <<'EOF'
import io, os
src = io.open(".gitignore", encoding="utf-8").read() if os.path.exists(".gitignore") else ""
need = ["tunnel.url", "*.pid", "*.log", "__pycache__/", "data/", "mybot_code.txt"]
add = [x for x in need if x not in src]
if add:
    io.open(".gitignore", "w", encoding="utf-8").write(
        src.rstrip("\n") + "\n" + "\n".join(add) + "\n")
    print("== .gitignore дополнен:", ", ".join(add))
else:
    print("== .gitignore уже полный")
EOF

# --- 2) manifest.sh: постоянный инструмент пересчёта (правило урока 12: хэши -- последний шаг) ---
cat > manifest.sh << 'MEOF'
#!/bin/sh
# manifest.sh -- пересчёт манифеста курса. Запускать ПОСЛЕДНИМ шагом любого пакета правок.
set -e
cd "$(dirname "$0")"
python - <<'EOF'
import hashlib, io, os, time
EXCLUDE_FILES = {"MANIFEST.txt", "MANIFEST_CHECK.txt", "codeshot.sh",
                 "manifest.sh", "mybot_code.txt",
                 "fix_order.sh", "fix_manifest.sh", "fix_fonts_eofs.sh",
                 "fix_leak.sh", "prepare_sale.sh", "patch_content.sh"}
EXCLUDE_DIR = {"__pycache__", "data"}
rows = []
for root, dirs, files in os.walk("."):
    if ".git" in root.split(os.sep):
        continue
    if os.path.relpath(root, ".").split(os.sep)[0] in EXCLUDE_DIR:
        continue
    for f in files:
        if f in EXCLUDE_FILES or f == "tunnel.url":
            continue
        rel = os.path.relpath(os.path.join(root, f), ".").replace(os.sep, "/")
        rows.append((hashlib.sha256(open(rel, "rb").read()).hexdigest(), rel))
rows.sort(key=lambda x: x[1])
body = "\n".join("%s  %s" % (h, r) for h, r in rows)
io.open("MANIFEST_CHECK.txt", "w", encoding="utf-8").write(body + "\n")
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    "МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\n"
    "Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования\n"
    "Автор: Беспалов Сергей Сергеевич (l3espalov)\n"
    "Дата расчёта: %s\nАлгоритм: SHA-256\n\n" % time.strftime("%d.%m.%Y %H:%M")
    + "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
    "В проверке не участвуют манифесты, служебные патч-скрипты, дампы бота,\n"
    "tunnel.url (живой адрес) и содержимое data/ и __pycache__/.\n"
    "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n")
print("== MANIFEST:", len(rows), "файлов")
EOF
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! MANIFEST не сходится"
MEOF

# --- 3) eof2.sh и eof3.sh -- недостающие скрипты уроков 02 и 03 ---
cat > eof2.sh << 'E2EOF'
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
E2EOF

cat > eof3.sh << 'E3EOF'
#!/data/data/com.termux/files/usr/bin/sh
# eof3.sh -- результат урока 03: каркасы JSON-файлов данных (идемпотентно)
mkdir -p ~/mybot/data
[ -f ~/mybot/data/config.json ]   || echo '{"questions": []}' > ~/mybot/data/config.json
[ -f ~/mybot/data/tokens.json ]   || echo '{}' > ~/mybot/data/tokens.json
[ -f ~/mybot/data/users.json ]    || echo '{}' > ~/mybot/data/users.json
[ -f ~/mybot/data/results.json ]  || echo '{"results": []}' > ~/mybot/data/results.json
[ -f ~/mybot/data/sessions.json ] || echo '{"sessions": []}' > ~/mybot/data/sessions.json
echo "eof3: каркасы данных готовы в ~/mybot/data"
for f in config.json tokens.json users.json results.json sessions.json; do
    python -m json.tool ~/mybot/data/$f > /dev/null && echo "  $f: валиден"
done
E3EOF
sh eof2.sh
sh eof3.sh

# --- 4) правки уроков: практика в 10-12, отсылки на eof2/eof3, эволюция имён в 03 ---
python - <<'PYEOF'
import io

def append_once(path, anchor, text):
    src = io.open(path, encoding="utf-8").read()
    if anchor in src:
        print("  %s: уже есть" % path)
        return
    io.open(path, "w", encoding="utf-8").write(src.rstrip("\n") + "\n\n" + text + "\n")
    print("  %s: дополнено" % path)

def insert_before(path, anchor, text):
    src = io.open(path, encoding="utf-8").read()
    if "## Практика" in src:
        print("  %s: практика уже есть" % path)
        return
    i = src.index(anchor)
    io.open(path, "w", encoding="utf-8").write(src[:i] + text + "\n" + src[i:])
    print("  %s: практика добавлена" % path)

append_once("lessons/02_anatomy.md", "eof2.sh из корня курса",
"""Готовый eof2.sh лежит в корне курса и ничего не перезаписывает: файлы,
которые уже есть, не трогает. Замечание к скелету: в живом тест-боте из
уроков 10-12 файл секретов называется bot_secrets.py -- eof2.sh из корня
курса использует его сразу.""")

append_once("lessons/03_data.md", "## Мелочь: имена файлов эволюционировали",
"""## Мелочь: имена файлов эволюционировали

Таблица выше писалась под каркас; к урокам 10-12 имена изменились:
config.json стал questions.json (формат q/options/correct -- урок 11),
tokens.json исчез -- сессии живут в sessions.json (урок 10),
users.json поглотился results.json -- прогресс теперь в самих результатах.
Смысл таблицы не в именах, а в правиле: каждый файл имеет одного писца
и понятного читателя.""")

append_once("lessons/03_data.md", "eof3.sh из корня курса",
"""Готовый eof3.sh лежит в корне курса: создаёт все пять каркасов сразу
и проверяет каждый json.tool-ом (идемпотентно: существующие не трогает).

    sh /storage/emulated/0/DCIM/max_bot_course/eof3.sh""")

append_once("lessons/01_env.md", "## Мелочь: имя файла секретов",
"""## Мелочь: имя файла секретов

В тест-боте этого курса файл с токеном называется bot_secrets.py
(уроки 10-12), в рабочих проектах -- например, в ~/downloads/KMVP --
он может зваться bot_config.py. Имя не принципиально: принципиально,
что файл исключён из git (урок 09).""")

insert_before("lessons/10_mybot_web.md", "## EOF урока",
"""## Практика

1. python ~/mybot/web.py -- окно 1;
2. боту в MAX: "тест" -- получи ссылку и открой её;
3. открой ссылку с выдуманным токеном /t?token=deadbeef -- должна быть
   страница "Ссылка недействительна": защита по токену работает;
4. ответь на все вопросы -- страница "Результат: N из N".
""")

insert_before("lessons/11_mybot_bank.md", "## EOF урока",
"""## Практика

1. добавь пятый вопрос через sh eof7b.sh (урок 12 банка пополняется
   без перезапуска) и проверь: страница теста теперь из 5 вопросов;
2. переименуй data/questions.json в questions.json.old и обнови страницу
   -- тест должен остаться на трёх запасных вопросах (fallback жив);
3. верни файл обратно и проверь, что пятый вопрос снова виден.
""")

insert_before("lessons/12_mybot_stats.md", "## EOF урока",
"""## Практика

1. пройди тест заново: "тест" -> 4 вопроса -> "Результат";
2. отправь боту "стат" -- в списке должна появиться строка с твоим
   именем из MAX и свежим временем;
3. сравни со старыми записями: те, что были до этого урока, тоже
   покажутся с именем -- имя подтянуто с последней сессии.
""")
PYEOF

# --- 5) eof9.sh: закрываем оба имени файла секретов ---
sed -i 's/^bot_config.py$/bot_config.py\nbot_secrets.py/' eof9.sh
grep -q "bot_secrets.py" eof9.sh && echo "== eof9.sh: bot_secrets.py в gitignore"

# --- 6) README: доводим до реального состава ---
python - <<'EOF'
import io
p = "README.txt"
src = io.open(p, encoding="utf-8").read()
if "13 уроков" not in src:
    src = src.replace("lessons/07_tunnel.md -- 8 уроков",
                      "lessons/12_mybot_stats.md -- 13 уроков")
if "codeshot.sh" not in src:
    src = src.replace("  dump_code.sh      -- слить весь код в один txt",
                      "  dump_code.sh      -- слить весь код в один txt\n"
                      "  codeshot.sh       -- git-тег + tar.gz + txt-снимок состояния курса")
if "LICENSE_SALE" not in src:
    src += ("\nПРОДАЖА\n"
            "  Коммерческая редакция лицензии -- LICENSE_SALE.txt (версия 2.0).\n"
            "  Бесплатное распространение -- по LICENSE.txt 1.1.\n")
io.open(p, "w", encoding="utf-8").write(src)
print("== README обновлён")
EOF

# --- 7) фиксация: манифест -- ПОСЛЕДНИМ шагом, потом коммит и снимок ---
sh manifest.sh
git add -A
git commit -q -m "Ревизия содержания: git-гигиена (tunnel.url, data/, pycache), eof2/eof3 как файлы, практика в 10-12, эволюция имён в 03, README и manifest.sh. 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "содержание-отревизировано"
echo "== ГОТОВО"
