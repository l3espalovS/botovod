#!/bin/sh
# manifest.sh -- пересчёт манифеста курса. Запускать ПОСЛЕДНИМ шагом любого пакета правок.
set -e
cd "$(dirname "$0")"
python - <<'EOF'
import hashlib, io, os, time
EXCLUDE_FILES = {"MANIFEST.txt", "MANIFEST_CHECK.txt", "codeshot.sh",
                 "manifest.sh", "mybot_code.txt",
                 "fix_order.sh", "fix_manifest.sh", "fix_fonts_eofs.sh",
                 "fix_leak.sh", "prepare_sale.sh", "patch_content.sh",
                 "fix16.sh", "fix_train_exam.sh", "make_sale.sh",
                 "fix_pkg_check.sh", "make_buyer.sh", "add_windows.sh"}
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
