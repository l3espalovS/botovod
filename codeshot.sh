#!/bin/sh
# snapshot.sh -- снимок курса: тег + tar.gz для отката + txt для чтения
# Usage: sh snapshot.sh [название]
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
SNAPDIR=/storage/emulated/0/DCIM/max_bot_course_snapshots
cd "$COURSE"

git add -A
if ! git diff --cached --quiet; then
    git commit -q -m "Снимок перед ${1:-очередным уроком} $(date +%d.%m.%Y)"
fi

N=$(( $(git tag -l "snapshot-*" | wc -l) + 1 ))
TAG="snapshot-$(printf '%02d' $N)"
git tag -f "$TAG" -m "Снимок: ${1:-без названия}"

mkdir -p "$SNAPDIR"
tar -czf "$SNAPDIR/$TAG.tar.gz" --exclude='.git' .

# txt-версия: сводка + все текстовые файлы, читается на телефоне
python - <<EOF
import io, os, subprocess, time
tag = "$TAG"
out = io.open("$SNAPDIR/%s.txt" % tag, "w", encoding="utf-8")
out.write("Снимок курса: %s\\n" % tag)
out.write("Название: ${1:-без названия}\\n")
out.write("Дата: %s\\n" % time.strftime("%d.%m.%Y %H:%M"))
out.write("Коммит: %s\\n\\n" % subprocess.check_output(
    ["git", "rev-parse", "--short", "HEAD"]).decode().strip())
out.write("== СОСТАВ КУРСА ==\\n")
texts = []
for root, dirs, files in os.walk("."):
    if ".git" in root:
        continue
    for f in sorted(files):
        p = os.path.join(root, f)
        if p.endswith((".md", ".sh", ".py", ".json", ".txt")):
            texts.append(p)
for p in sorted(texts):
    out.write("  %s\\n" % p)
out.write("\\n== СОДЕРЖИМОЕ ФАЙЛОВ ==\\n")
for p in sorted(texts):
    out.write("\\n---- %s ----\\n" % p)
    try:
        out.write(io.open(p, encoding="utf-8").read())
    except Exception as e:
        out.write("<не прочитано: %r>\\n" % e)
out.close()
print("txt: %s/%s.txt (%s файлов)" % ("$SNAPDIR", tag, len(texts)))
EOF

echo "== снимок $TAG создан (tar.gz + txt)"
ls -la "$SNAPDIR" | tail -4
