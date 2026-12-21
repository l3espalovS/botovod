#!/data/data/com.termux/files/usr/bin/sh
# eof9.sh -- каркас git для рабочего бота
PROJ="$1"
[ -z "$PROJ" ] && echo "Использование: sh eof9.sh /путь/к/проекту" && exit 1
cd "$PROJ" || exit 1
cat > .gitignore <<'GI'
bot_config.py
bot_secrets.py
*.log
*.pid
tunnel.*
data/
__pycache__/
GI
git init -b main
echo "eof9: .gitignore и репозиторий готовы"
