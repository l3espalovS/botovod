#!/data/data/com.termux/files/usr/bin/sh
# tunnel.sh -- запустить туннель cloudflared в фоне
cd "$(dirname "$0")"

if [ -f tunnel.pid ] && kill -0 "$(cat tunnel.pid)" 2>/dev/null; then
    echo "Туннель уже работает (PID $(cat tunnel.pid))"
    tail -5 tunnel.log 2>/dev/null
    exit 0
fi

rm -f tunnel.url
nohup sh -c 'cloudflared tunnel --url http://127.0.0.1:8910 --protocol http2 2>&1 | tee tunnel.log' >/dev/null 2>&1 &
echo $! > tunnel.pid
echo "Жду адрес туннеля..."
for i in $(seq 1 30); do
    sleep 2
    if grep -o "https://[a-z0-9-]*\.trycloudflare\.com" tunnel.log >/dev/null 2>&1; then
        break
    fi
done
URL=$(grep -o "https://[a-z0-9-]*\.trycloudflare\.com" tunnel.log | head -1)
if [ -n "$URL" ]; then
    echo "$URL" > tunnel.url
    echo "Туннель запущен (PID $(cat tunnel.pid))"
    echo "Адрес: $URL"
    echo "Не забудь: отправь себе в MAX ссылку с токеном, заменив хост на этот адрес"
else
    echo "Адрес не получен за 60 сек -- смотри tunnel.log"
fi
