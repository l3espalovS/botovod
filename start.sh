#!/bin/bash
cd "$(dirname "$0")"
if [ -f data/courseweb.pid ] && kill -0 $(cat data/courseweb.pid) 2>/dev/null
then echo "Уже запущен: http://127.0.0.1:8910"; exit 0; fi
python3 courseweb.py >> data/course.log 2>&1 &
echo $! > data/courseweb.pid
sleep 1
echo "Запущено: http://127.0.0.1:8910 (pid $(cat data/courseweb.pid))"
