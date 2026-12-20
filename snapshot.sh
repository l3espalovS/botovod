#!/data/data/com.termux/files/usr/bin/sh
# snapshot.sh -- снимок кода курса без секретов
cd "$(dirname "$0")"
command -v zip >/dev/null 2>&1 || pkg install -y zip
STAMP=$(date +%Y%m%d_%H%M)
OUT="/storage/emulated/0/Download/max_bot_course_snapshot_${STAMP}.zip"
zip -r -q "$OUT" . \
    -x "state.json" "bot_state.json" "chat_sessions.json" \
       "*.log" "*.pid" "__pycache__/*" ".thumbnails/*"
echo "== снимок: $OUT"
echo "== файлов: $(unzip -l "$OUT" | tail -1 | awk '{print $2}')"
echo "== размер: $(du -h "$OUT" | cut -f1)"
echo "== секреты исключены: state.json, bot_state.json, chat_sessions.json, логи, pid"
