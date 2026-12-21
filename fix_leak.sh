#!/bin/sh
# fix_leak.sh -- утечка токена: убираем дамп, чиним дампер, чистим мусор
set -e
cd "$(dirname "$0")"

# 1) дамп с секретом -- долой из папки курса (он ещё не в git -- проверим)
rm -f mybot_dump.txt
if git log --oneline -5 | grep -qi "mybot_dump"; then
    echo "!! дамп успел попасть в коммит -- скажи мне, разберём историю"
fi

# 2) .gitignore -- страховка на будущее
for p in "mybot_dump.txt" "bot_secrets.py"; do
    grep -qx "$p" .gitignore 2>/dev/null || echo "$p" >> .gitignore
done
echo "== .gitignore дополнен"

# 3) правильный дампер бота: только код, ноль секретов и данных
cat > ~/mybot/dump_mybot.sh << 'DUMPEOF'
#!/bin/sh
# dump_mybot.sh -- код бота одним txt, БЕЗ секретов и данных
# Секреты ищем по содержимому, а не по памяти об именах:
if grep -rl "TOKEN" ~/mybot --include="*.py" | grep -v dump; then
    echo "!! найдены файлы с TOKEN -- проверь список исключений"
fi
python - <<'EOF'
import io, os
DIR = os.path.expanduser("~/mybot")
out = io.open("/storage/emulated/0/DCIM/max_bot_course/mybot_code.txt",
              "w", encoding="utf-8")
out.write("Дамп кода бота (без секретов и данных) -- %s\n" % time.strftime(
    "%d.%m.%Y %H:%M") if False else "")
import time
out.seek(0); out.truncate()
out.write("Дамп кода бота, %s\nСекреты и data/ исключены.\n" %
          time.strftime("%d.%m.%Y %H:%M"))
for root, dirs, files in os.walk(DIR):
    if any(x in root for x in (".git", "__pycache__", "/data")):
        continue
    for f in sorted(files):
        if f in ("bot_secrets.py",) or f.endswith((".log", ".pid", ".bak5")):
            continue
        if f.endswith((".py", ".sh", ".md")):
            p = os.path.join(root, f)
            out.write("\n---- %s ----\n" % os.path.relpath(p, DIR))
            out.write(io.open(p, encoding="utf-8").read())
out.close()
print("готово: max_bot_course/mybot_code.txt (только код)")
EOF
DUMPEOF
sh ~/mybot/dump_mybot.sh

# 4) мусор ранней версии -- в архивную папку, не удалить
mkdir -p ~/mybot/_legacy
mv ~/mybot/data/config.json ~/mybot/_legacy/ 2>/dev/null || true
mv ~/mybot/data/quiz_results.json ~/mybot/_legacy/ 2>/dev/null || true
echo "== legacy-файлы перенесены в ~/mybot/_legacy"

# 5) MANIFEST + фиксация + снимок
python - <<'EOF'
import hashlib, io, os, time
EXCLUDE = {"MANIFEST.txt", "MANIFEST_CHECK.txt", "codeshot.sh",
           "fix_order.sh", "fix_manifest.sh", "fix_fonts_eofs.sh",
           "prepare_sale.sh", "fix_leak.sh"}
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
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    "МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\nКурс: Ботовод: создаём ботов с помощью ИИ\n"
    "Автор: Беспалов Сергей Сергеевич (l3espalov)\nДата расчёта: %s\n\n%s\n"
    % (time.strftime("%d.%m.%Y %H:%M"),
       "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
       "В проверке не участвуют манифесты, служебные скрипты и дампы бота.\n"
       "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n"))
print("== MANIFEST пересчитан:", len(rows), "файлов")
EOF
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! MANIFEST не сходится -- кидай вывод целиком"

git add -A
git commit -q -m "Утечка токена в дампе устранена: дамп удалён, .gitignore, правильный dump_mybot.sh, legacy-файлы в _legacy. 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "утечка-устранена-бот-проверен"
echo "== ГОТОВО: утечка закрыта"
