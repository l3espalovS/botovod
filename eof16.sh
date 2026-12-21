#!/bin/sh
# eof16.sh -- упаковка тест-бота для передачи заказчику (без секретов)
set -e
python - <<'EOF'
import os, zipfile
src = os.path.expanduser("~/mybot")
dst = "/storage/emulated/0/Download/mybot_package.zip"
z = zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED)
n = 0
for root, dirs, files in os.walk(src):
    if any(x in root for x in (".git", "__pycache__")):
        continue
    for f in sorted(files):
        if f == "bot_secrets.py" or f.endswith((".log", ".pid", ".bak5",
                                                ".bak6", ".bak7", ".bak8")):
            continue
        p = os.path.join(root, f)
        rel = os.path.relpath(p, src)
        if rel.startswith("data") and f != "questions.json":
            continue  # каркас results/sessions заказчику не нужен
        z.write(p, os.path.join("mybot", rel))
        n += 1
z.close()
print("== пакет бота: %s (%d файлов, секреты и данные исключены)" % (dst, n))
EOF
