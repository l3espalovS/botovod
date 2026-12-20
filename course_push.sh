#!/data/data/com.termux/files/usr/bin/sh
# course_push.sh -- фиксация и заливка курса на GitHub
# репозиторий: github.com/l3espalovS/botovod
cd "$(dirname "$0")"

GITDIR="$HOME/gitwork/botovod"
# синхронизируем рабочую копию из /storage, если она есть
if [ -d "$GITDIR" ]; then
    cp -r -f . "$GITDIR/" 2>/dev/null
    cd "$GITDIR"
fi

git add -A
if git diff --cached --quiet; then
    echo "Изменений нет -- коммитить нечего"
    exit 0
fi

git commit -m "Обновление курса. Фиксация $(date +%d.%m.%Y)"
git push -u origin main && echo "== ЗАЛИТО: $(date +%d.%m.%Y)"
