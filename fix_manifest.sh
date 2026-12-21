#!/bin/sh
# fix_manifest.sh -- MANIFEST: пересчёт ПОСЛЕ всех правок,
# чек-файл без само-ссылки (как в родном пакете)
set -e
cd "$(dirname "$0")"
python - <<'EOF'
import hashlib, io, os, time
EXCLUDE = {"MANIFEST.txt", "MANIFEST_CHECK.txt",
           "codeshot.sh", "fix_order.sh"}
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
head = ("МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\n"
        "Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования\n"
        "Автор: Беспалов Сергей Сергеевич (l3espalov)\n"
        "Дата расчёта: %s\nАлгоритм: SHA-256\n\n" % time.strftime("%d.%m.%Y %H:%M"))
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    head + "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
    "В проверке не участвуют MANIFEST.txt, MANIFEST_CHECK.txt,\n"
    "codeshot.sh и fix_order.sh: чек-файл не может проверять сам себя.\n"
    "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n")
io.open("MANIFEST_CHECK.txt", "w", encoding="utf-8").write(body + "\n")
print("== MANIFEST пересчитан:", len(rows), "файлов (после всех правок)")
EOF
sha256sum -c MANIFEST_CHECK.txt 2>&1 | tail -2
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! снова не сходится -- кидай вывод целиком"
git add -A
git commit -q -m "MANIFEST: пересчёт после правок, чек без само-ссылки. 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "manifest-сходится"
