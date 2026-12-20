#!/data/data/com.termux/files/usr/bin/sh
set -e
echo "== Установка курса: Termux/Linux"
if command -v pkg >/dev/null 2>&1; then pkg install -y python git zip
else apt-get install -y python3 git zip; fi
python3 --version
echo "== Готово. Запуск: sh start.sh   Стоп: sh stop.sh"
