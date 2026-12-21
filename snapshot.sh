#!/bin/sh
# snapshot.sh -- снимок курса: тег + архив вне репозитория
# Usage: sh snapshot.sh [название]
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
SNAPDIR=/storage/emulated/0/DCIM/max_bot_course_snapshots
cd "$COURSE"

# незакоммиченное -- в коммит с меткой снимка
git add -A
if ! git diff --cached --quiet; then
    git commit -q -m "Снимок перед ${1:-очередным уроком} $(date +%d.%m.%Y)"
fi

# номер снимка: по количеству тегов снапшотов
N=$(( $(git tag -l "snapshot-*" | wc -l) + 1 ))
TAG="snapshot-$(printf '%02d' $N)"
git tag -f "$TAG" -m "Снимок: ${1:-без названия}"

# архив снапшота -- в соседнюю папку, не в репозиторий
mkdir -p "$SNAPDIR"
tar -czf "$SNAPDIR/$TAG.tar.gz" --exclude='.git' .
echo "== снимок $TAG создан"
git tag -l "snapshot-*" | tail -3
ls -la "$SNAPDIR" | tail -3
