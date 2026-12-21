#!/bin/sh
# fix_fonts_eofs.sh -- шрифты во всех уроках + eof-разделы: 06,07,08,10,11,12
set -e
cd "$(dirname "$0")"

python - <<'PYEOF'
import io, os, re

ENTS = {"laquo": "«", "raquo": "»", "mdash": "—",
        "ndash": "–", "hellip": "…", "nbsp": " "}
GOOD = {9744: "☐", 9745: "☑", 8594: "→", 8592: "←"}

def fix_md(path):
    src = io.open(path, encoding="utf-8").read()
    out, fence, changed = [], False, 0
    for ln in src.split("\n"):
        if ln.strip().startswith("```"):
            fence = not fence
            out.append(ln)
            continue
        if fence:
            out.append(ln)
            continue
        new = re.sub(r"&#(\d+);",
                     lambda m: GOOD.get(int(m.group(1)), m.group(0)), ln)
        for k, v in ENTS.items():
            new = new.replace("&%s;" % k, v)
        new = re.sub(r"^[ \t]{6,}", "", new)      # гигантский отступ -> 0
        new = re.sub(r"[ \t]{6,}", " ", new)      # пробельная полоса -> пробел
        if new != ln:
            changed += 1
        out.append(new)
    if changed:
        io.open(path, "w", encoding="utf-8").write("\n".join(out))
    return changed

total = 0
for f in sorted(os.listdir("lessons")):
    if f.endswith(".md"):
        n = fix_md(os.path.join("lessons", f))
        if n:
            print("  %s: нормализовано строк: %d" % (f, n))
            total += n
print("== шрифты/пробелы: нормализовано строк всего:", total)

# --- eof-разделы по контексту каждого урока ---
SECTIONS = {
    "lessons/05_chat.md": (None, None),  # заголовок приводим к стандарту ниже
    "lessons/06_final.md": ("EOF урока: скрипт eof6.sh",
        """## EOF урока: скрипт eof6.sh

Результат урока -- работающая связка чат+веб+данные. Готовый eof6.sh
лежит в корне курса: создаёт web.py со страницей теста и прогоняет
py_compile.

    sh /storage/emulated/0/DCIM/max_bot_course/eof6.sh

Прогон урока: python ~/mybot/main.py (окно 1), python ~/mybot/web.py
(окно 2), затем "тест" -> ссылка -> тест -> "стат".
"""),
    "lessons/07_tunnel.md": ("EOF урока: скрипты tunnel.sh и untunnel.sh",
        """## EOF урока: скрипты tunnel.sh и untunnel.sh

Артефакт урока -- два скрипта в корне курса:

    sh tunnel.sh      # поднимает туннель, адрес пишет в tunnel.url
    sh untunnel.sh    # закрывает туннель

Проверка урока: ссылка из tunnel.url открывается с чужого устройства,
после работы туннель закрыт -- стальное правило №3 из README.
"""),
    "lessons/08_alice.md": ("EOF урока: скрипт eof8a.sh",
        """## EOF урока: скрипт eof8a.sh

Создаёт шаблон промпта-ТЗ по правилам урока: роль, пользователи,
функции, данные, среда, критерий готовности -- файл в ~/mybot/prompts/.

    sh /storage/emulated/0/DCIM/max_bot_course/eof8a.sh
"""),
    "lessons/10_mybot_web.md": ("EOF урока: скрипт eof6.sh",
        """## EOF урока: скрипт eof6.sh

Результат этого урока -- веб-слой теста (web.py). Готовый скрипт
лежит в корне курса:

    sh /storage/emulated/0/DCIM/max_bot_course/eof6.sh
"""),
    "lessons/11_mybot_bank.md": ("EOF урока: скрипты eof7.sh и eof7b.sh",
        """## EOF урока: скрипты eof7.sh и eof7b.sh

Банк вопросов и идемпотентное пополнение -- два скрипта в корне курса:

    sh /storage/emulated/0/DCIM/max_bot_course/eof7.sh    # перенос банка в web.py
    sh /storage/emulated/0/DCIM/max_bot_course/eof7b.sh   # добавление вопроса в банк
"""),
    "lessons/12_mybot_stats.md": ("EOF урока: скрипт eof8.sh",
        """## EOF урока: скрипт eof8.sh

Результат урока -- статистика по пользователям. Готовый eof8.sh лежит
в корне курса: сохраняет имя из sender.name в сессию, переносит его
в результаты и переписывает cmd_stat с группировкой по пользователям.

    sh /storage/emulated/0/DCIM/max_bot_course/eof8.sh
"""),
}

for path, (anchor, text) in SECTIONS.items():
    if anchor is None:
        src = io.open(path, encoding="utf-8").read()
        new = src.replace("## EOF: собрать чат-слой",
                          "## EOF урока: скрипт eof5.sh")
        if new != src:
            io.open(path, "w", encoding="utf-8").write(new)
            print("  %s: заголовок eof-раздела приведён к стандарту" % path)
        else:
            print("  %s: eof-раздел уже есть" % path)
        continue
    src = io.open(path, encoding="utf-8").read()
    if anchor in src:
        print("  %s: eof-раздел уже есть" % path)
    else:
        io.open(path, "w", encoding="utf-8").write(src.rstrip("\n") + "\n\n" + text)
        print("  %s: eof-раздел добавлен" % path)

# --- диагностика урока 5: осталось ли что-то подозрительное ---
sus = []
for i, ln in enumerate(io.open("lessons/05_chat.md", encoding="utf-8"), 1):
    if "&#" in ln or "\\x" in ln:
        sus.append("строка %d: %s" % (i, ln.strip()[:80]))
print("== диагностика 05_chat.md:", sus if sus else "подозрительных строк нет")
PYEOF

# --- eof8a.sh: шаблон ТЗ для урока 08 ---
cat > eof8a.sh << 'EOFA'
#!/data/data/com.termux/files/usr/bin/sh
# eof8a.sh -- шаблон промпта-ТЗ (урок 08: правила разработки с Алисой)
mkdir -p ~/mybot/prompts
cat > ~/mybot/prompts/шаблон-ТЗ.md <<'TPL'
# ТЗ для Алисы: <название проекта>

## Роль
<кто исполняет: например, "ты -- инженер по охране труда">

## Пользователи и их цели
<кто пользуется и зачем -- по одному пункту на роль>

## Функции
<списком, каждая -- одно действие пользователя>

## Данные
<что храним: файлы, формат, кто пишет и кто читает>

## Среда
<Termux на Android, python 3.x, порты, библиотеки>

## Критерий готовности
<как проверяем: команда -> ожидаемый вывод>
TPL
echo "eof8a: шаблон ТЗ в ~/mybot/prompts/шаблон-ТЗ.md"
EOFA
sh eof8a.sh

# --- MANIFEST: пересчёт последним шагом (грабля, зафиксированная в уроке 12) ---
python - <<'EOF'
import hashlib, io, os, time
EXCLUDE = {"MANIFEST.txt", "MANIFEST_CHECK.txt",
           "codeshot.sh", "fix_order.sh", "fix_manifest.sh", "fix_fonts_eofs.sh"}
rows = []
for root, dirs, files in os.walk("."):
    if ".git" in root.split(os.sep):
        continue
    for f in files:
        if f in EXCLUDE:
            continue
        rel = os.path.relpath(os.path.join(root, f), ".").replace(os.sep, "/")
        rows.append((hashlib.sha256(open(rel, "rb").read()).hexdigest(), rel))
rows.sort(key=lambda x: x[1])
body = "\n".join("%s  %s" % (h, r) for h, r in rows)
io.open("MANIFEST_CHECK.txt", "w", encoding="utf-8").write(body + "\n")
head = ("МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\n"
        "Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования\n"
        "Автор: Беспалов Сергей Сергеевич (l3espalov)\n"
        "Дата расчёта: %s\nАлгоритм: SHA-256\n\n" % time.strftime("%d.%m.%Y %H:%M"))
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    head + "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
    "В проверке не участвуют MANIFEST.txt, MANIFEST_CHECK.txt и служебные скрипты.\n"
    "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n")
print("== MANIFEST пересчитан:", len(rows), "файлов")
EOF
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! MANIFEST не сходится -- кидай вывод целиком"

git add -A
git commit -q -m "Шрифты/пробелы во всех уроках + eof-разделы: 06,07,08,10,11,12; eof8a.sh (шаблон ТЗ). 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "eof-разделы-во-всех-уроках"
echo "== ГОТОВО: проверь урок 5 в браузере (F5/обнови)"
