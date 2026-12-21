#!/bin/sh
# make_sale.sh -- чистый продаваемый пакет: git archive без истории и секретов
set -e
cd "$(dirname "$0")"

sed -i 's/именцованными/именованными/' lessons/16_mybot_final.md 2>/dev/null || true
git rm -q --cached mybot_code.txt 2>/dev/null || true

# верификация eof14 (вывод был обрезан при вставке)
python -m py_compile ~/mybot/main.py ~/mybot/web.py \
    && echo "== бот: синтаксис OK"
ls ~/mybot/data/questions_ot.json >/dev/null 2>&1 \
    && echo "== банк questions_ot.json на месте" \
    || echo "!! eof14 не доложил банк -- кидай вывод, добью"
ls lessons/14_* >/dev/null 2>&1 && echo "== урок 14 на месте"
grep -q '"quiz": quiz' ~/mybot/main.py && echo "== main.py: урок 14 применён"

sh manifest.sh
git add -A
git commit -q -m "make_sale.sh: чистый пакет из git archive; mybot_code.txt вне git; опечатка в уроке 16. 21.12.2026" || true
git push || echo "== push не прошёл, сохранено локально"

git archive --format=zip -o /storage/emulated/0/Download/botovod_course_v1.zip HEAD
echo "== архив собран: Download/botovod_course_v1.zip"

python - <<'EOF'
import zipfile
z = zipfile.ZipFile("/storage/emulated/0/Download/botovod_course_v1.zip")
names = z.namelist()
print("файлов в пакете:", len(names))
bad = [n for n in names if any(x in n.lower() for x in
       ("tunnel.url", "bot_secrets", "mybot_code", ".git", "data/", "__pycache__"))]
print("секреты/мусор:", "ЧИСТО" if not bad else "НАЙДЕНЫ: %s" % bad)
print("уроков в пакете:", len([n for n in names if n.startswith("lessons/")]))
EOF

sh codeshot.sh "продаваемый-пакет-собран"
echo "== ГОТОВО: пакет в Download/botovod_course_v1.zip"
