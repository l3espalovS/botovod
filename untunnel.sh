#!/data/data/com.termux/files/usr/bin/sh
# untunnel.sh -- остановить туннель
cd "$(dirname "$0")"

if [ ! -f tunnel.pid ]; then
    echo "Туннель не запущен (нет tunnel.pid)"
    exit 0
fi

PID=$(cat tunnel.pid)
if kill -0 "$PID" 2>/dev/null; then
    kill "$PID"
    echo "Туннель остановлен (PID $PID)"
else
    echo "Процесс $PID уже не работает"
fi

rm -f tunnel.pid tunnel.url
