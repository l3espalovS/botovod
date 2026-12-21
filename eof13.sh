#!/bin/sh
# eof13.sh -- урок 13: публичная ссылка через туннель (переносимая версия)
set -e
COURSE="$(cd "$(dirname "$0")" && pwd)"
export COURSE

if ls "$COURSE"/lessons/13_* 2>/dev/null | grep -q .; then
    echo "!! урок 13 уже занят"
    exit 1
fi
cat > "$COURSE"/lessons/13_mybot_public.md << 'MD'
# Урок 13. Публичная ссылка: тест для реальных людей

## Проблема 127.0.0.1

Ссылка вида http://127.0.0.1:8902 открывается только на том телефоне,
где живёт сервер. Работнику с его собственного телефона она бесполезна:
127.0.0.1 -- это "сам себя", а сервер не у него.

## Туннель

tunnel.sh поднимает внешний адрес и пишет его в tunnel.url (в корне
курса). Адрес временный: туннель закрыт -- ссылка умерла. Это режим:
ссылка выдаётся на время тестирования.

## Патч

cmd_test читает tunnel.url при каждой команде "тест": если адрес есть,
ссылка собирается на его основе; если туннель закрыт -- отдаётся
привычный 127.0.0.1. Страницу теста защищает токен сессии, а не
секретность адреса; tunnel.url публикуем только внутри ссылки от бота
(стальное правило №3).

## Практика

1. sh tunnel.sh -- затем cat tunnel.url: там внешний https-адрес;
2. перезапусти main.py и отправь "тест" -- в сообщении будет ссылка
   с адресом туннеля, а не 127.0.0.1;
3. открой её с другого устройства -- страница теста должна открыться;
4. sh untunnel.sh -- и "тест" снова отдаёт локальную ссылку.

## EOF урока: скрипт eof13.sh

    sh eof13.sh
MD
echo "== урок 13 создан"

cd ~/mybot
[ -f main.py ] && cp main.py main.py.bak6
python - <<'PE13'
import io, os
COURSE = os.environ["COURSE"]
src = io.open("main.py", encoding="utf-8").read()
if "tunnel.url" in src:
    print("main.py: правка уже стоит")
else:
    old = ('    send(chat_id, "Ссылка на тест (живёт 24 часа):\\n"\n'
           '        "http://127.0.0.1:8902/t?token=" + token)')
    assert old in src, (
        "строка ссылки в main.py не найдена -- напиши автору курса: "
        "L3espalov@yandex.ru")
    new = ('    base = ""\n'
           '    try:\n'
           '        with open(os.path.join(COURSE, "tunnel.url"),\n'
           '                  encoding="utf-8") as f:\n'
           '            base = f.read().strip().rstrip("/")\n'
           '    except OSError:\n'
           '        pass\n'
           '    link = (base if base else "http://127.0.0.1:8902") \\\n'
           '        + "/t?token=" + token\n'
           '    send(chat_id, "Ссылка на тест (живёт 24 часа):\\n" + link)')
    io.open("main.py", "w", encoding="utf-8").write(src.replace(old, new))
    print("main.py: ссылка собирается из tunnel.url")
PE13
python -m py_compile main.py && echo "eof13: main.py OK"

cd "$COURSE"
sh manifest.sh
echo "== ЗАЛИТО: урок 13. Перезапусти main.py"
