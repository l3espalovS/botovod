#!/bin/sh
# fix_pkg_check.sh -- честная проверка пакета + сборка v1 заново
set -e
cd "$(dirname "$0")"

git archive --format=zip -o /storage/emulated/0/Download/botovod_course_v1.zip HEAD
python - <<'EOF'
import zipfile
z = zipfile.ZipFile("/storage/emulated/0/Download/botovod_course_v1.zip")
names = z.namelist()
print("файлов в пакете:", len(names))
# .git/ с разделителем -- папка истории; .gitignore -- файл, он нужен
bad = [n for n in names if any(x in n.lower() for x in
       ("tunnel.url", "bot_secrets", "mybot_code", ".git/", "data/", "__pycache__"))]
print("секреты/мусор:", "ЧИСТО" if not bad else "НАЙДЕНЫ: %s" % bad)
ls = [n for n in names if n.startswith("lessons/")]
print("файлов в lessons/:", len(ls))
for n in sorted(ls):
    if not n.endswith(".md"):
        print("  не-урок в lessons/:", n)
print("уроков .md:", len([n for n in ls if n.endswith(".md")]))
EOF
sh codeshot.sh "пакет-проверен-честно"
echo "== ГОТОВО"
