#!/bin/sh
# fix_order.sh -- восстановление snapshot.sh, переезд мини-уроков, MANIFEST
set -e
cd "$(dirname "$0")"

# 1) моя версия снимка -> codeshot.sh (если ещё не переехала)
if grep -q "Снимок курса" snapshot.sh 2>/dev/null; then
    mv snapshot.sh codeshot.sh
    echo "== моя версия снимка теперь codeshot.sh"
fi

# 2) родной snapshot.sh из истории git -- по хэшу из MANIFEST
python - <<'EOF'
import hashlib, subprocess
target = "ea0e8f7cc299b0edb0796fa2cdd9c4dfd142da4b1cb1d176d2c8a4ce0eb61145"
commits = subprocess.check_output(
    ["git", "log", "--format=%h", "--", "snapshot.sh"]).decode().split()
for c in commits:
    try:
        blob = subprocess.check_output(["git", "show", c + ":snapshot.sh"])
    except subprocess.CalledProcessError:
        continue
    if hashlib.sha256(blob).hexdigest() == target:
        open("snapshot.sh", "wb").write(blob)
        print("== родной snapshot.sh восстановлен из коммита", c)
        break
else:
    print("!! хэш не найден в истории -- кидай вывод: git log -- snapshot.sh")
EOF

# 3) мини-уроки тест-бота -> нумерация 10+
if [ -f lessons/06_web.md ]; then
    git mv lessons/06_web.md lessons/10_mybot_web.md
    sed -i 's/^# Урок 6\./# Урок 10./' lessons/10_mybot_web.md
    echo "== 06_web.md -> 10_mybot_web.md"
fi
if [ -f lessons/07_bank.md ]; then
    git mv lessons/07_bank.md lessons/11_mybot_bank.md
    sed -i -e 's/^# Урок 7\./# Урок 11./' -e 's/из урока 6/из урока 10/' \
        -e 's/Грабля-родственник из урока 6/Грабля-родственник из урока 10/' \
        lessons/11_mybot_bank.md
    echo "== 07_bank.md -> 11_mybot_bank.md"
fi

# 4) MANIFEST заново: пакет изменился, хэши обязаны сходиться
python - <<'EOF'
import hashlib, io, os, time
rows = []
for root, dirs, files in os.walk("."):
    if ".git" in root.split(os.sep):
        continue
    for f in files:
        p = os.path.join(root, f)
        rel = os.path.relpath(p, ".").replace(os.sep, "/")
        if rel.startswith(("snapshot", "codeshot", "fix_order")):
            continue
        rows.append((hashlib.sha256(open(p, "rb").read()).hexdigest(), rel))
rows.sort(key=lambda x: x[1])
head = ("МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\n"
        "Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования\n"
        "Автор: Беспалов Сергей Сергеевич (l3espalov)\n"
        "Дата расчёта: %s\nАлгоритм: SHA-256\n\n" % time.strftime("%d.%m.%Y %H:%M"))
body = "\n".join("%s  %s" % (h, r) for h, r in rows)
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    head + "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
    "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n")
io.open("MANIFEST_CHECK.txt", "w", encoding="utf-8").write(
    "\n".join("%s  %s" % (h, r) for h, r in rows) + "\n")
print("== MANIFEST пересчитан:", len(rows), "файлов")
EOF
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! MANIFEST не сходится -- кидай вывод sha256sum -c MANIFEST_CHECK.txt | grep -v OK"

# 5) правило снимка -- в README курса
python - <<'EOF'
import io
p = "README.txt"
src = io.open(p, encoding="utf-8").read()
if "codeshot.sh" not in src:
    src = src.replace(
        "  3. После работы закрывай туннель: sh untunnel.sh",
        "  3. После работы закрывай туннель: sh untunnel.sh\n"
        "  4. Перед изменением курса -- sh codeshot.sh: git-тег + txt-снимок")
    io.open(p, "w", encoding="utf-8").write(src)
    print("== правило снимка добавлено в README")
else:
    print("README уже с правилом снимка")
EOF

# 6) фиксация и снимок нового порядка
git add -A
git commit -q -m "Порядок: родной snapshot.sh восстановлен, мой -- в codeshot.sh; мини-уроки 10/11; MANIFEST пересчитан. 21.12.2026"
if git remote | grep -q .; then
    git push || echo "== push не прошёл, сохранено локально"
fi
sh codeshot.sh "снимок-порядок-восстановлен"
echo "== ГОТОВО: порядок наведён"
