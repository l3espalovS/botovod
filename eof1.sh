#!/data/data/com.termux/files/usr/bin/sh
# eof1.sh -- результат урока 01: каркас проекта с конфигом
mkdir -p ~/mybot
cat > ~/mybot/bot_config.py <<'CFG'
# bot_config.py -- секреты проекта. В git этот файл НЕ попадает.
BOT_TOKEN   = "сюда_токен_MAX_бота"
ADMINS      = []          # заполните своим ID после команды /id
CHANNEL_ID  = 0           # заполните ID канала
GIGACHAT_KEY = ""         # ключ авторизации GigaChat
CFG
cat > ~/mybot/.gitignore <<'GI'
bot_config.py
*.log
*.pid
GI
echo "eof1: каркас создан в ~/mybot -- заполните bot_config.py"
