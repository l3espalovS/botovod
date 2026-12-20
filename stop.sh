#!/bin/bash
cd "$(dirname "$0")"
if [ -f data/courseweb.pid ]; then
  kill $(cat data/courseweb.pid) 2>/dev/null && echo "Остановлено"
  rm -f data/courseweb.pid
else echo "Не запущено"; fi
