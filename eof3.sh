#!/data/data/com.termux/files/usr/bin/sh
# eof3.sh -- результат урока 03: каркасы JSON-файлов данных (идемпотентно)
mkdir -p ~/mybot/data
[ -f ~/mybot/data/config.json ]   || echo '{"questions": []}' > ~/mybot/data/config.json
[ -f ~/mybot/data/tokens.json ]   || echo '{}' > ~/mybot/data/tokens.json
[ -f ~/mybot/data/users.json ]    || echo '{}' > ~/mybot/data/users.json
[ -f ~/mybot/data/results.json ]  || echo '{"results": []}' > ~/mybot/data/results.json
[ -f ~/mybot/data/sessions.json ] || echo '{"sessions": []}' > ~/mybot/data/sessions.json
echo "eof3: каркасы данных готовы в ~/mybot/data"
for f in config.json tokens.json users.json results.json sessions.json; do
    python -m json.tool ~/mybot/data/$f > /dev/null && echo "  $f: валиден"
done
