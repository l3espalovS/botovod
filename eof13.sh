#!/bin/sh
# eof13.sh -- урок 13: публичная ссылка через туннель
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
cd "$COURSE"

if ls lessons/13_* 2>/dev/null | grep -q .; then
    echo "!! урок 13 уже занят: $(ls lessons/13_*)"
    exit 1
fi
cat > lessons/13_mybot_public.md << 'MD'
# Урок 13. Публичная ссылка: тест для реальных людей

## Проблема 127.0.0.1

Ссылка вида http://127.0.0.1:8902 открывается только на том телефоне,
где живёт сервер. Работнику с его собственного телефона она бесполезна:
127.0.0.1 -- это "сам себя", а сервер не у него.

## Туннель

tunnel.sh поднимает внешний адрес и пишет его в tunnel.url. Адрес
временный: туннель закрыт -- ссылка умерла. Это не баг, а режим:
ссылка выдаётся на время тестирования.

## Патч

cmd_test читает tunnel.url при каждой команде "тест": если адрес есть,
ссылка собирается на его основе; если туннель закрыт -- отдаётся
привычный 127.0.0.1, и локальный прогон не ломается. Ни одного байта
секрета в этом нет: наружу уходит только адрес туннеля и токен сессии.

## Безопасность

Страницу теста защищает токен сессии, а не секретность адреса. Но
tunnel.url всё равно не публикуем (стальное правило №3): адрес
должен попадать к работнику только внутри ссылки от бота.

## Практика

1. sh tunnel.sh -- затем cat tunnel.url: там внешний https-адрес;
2. перезапусти бота и отправь "тест" -- в сообщении будет ссылка
   с адресом туннеля, а не 127.0.0.1;
3. открой её с другого устройства (или с телефона через мобильный
   интернет) -- страница теста должна открыться;
4. sh untunnel.sh -- и "тест" снова отдаёт локальную ссылку.

## EOF урока: скрипт eof13.sh

Результат урока -- правка cmd_test в ~/mybot/main.py: ссылка читается
из tunnel.url. Готовый eof13.sh лежит в корне курса:

    sh /storage/emulated/0/DCIM/max_bot_course/eof13.sh
MD
echo "== урок 13 создан"

cd ~/mybot
[ -f main.py ] && cp main.py main.py.bak6
python - <<'PYEOF'
src = open("main.py", encoding="utf-8").read()
if "tunnel.url" in src:
    print("main.py: правка уже стоит")
else:
    old = r'''    send(chat_id, "Ссылка на тест (живёт 24 часа):\n"
        "http://127.0.0.1:8902/t?token=" + token)'''
    assert old in src, "строка отправки ссылки не найдена -- кидай grep -n '127.0.0.1' main.py"
    new = ('    base = ""\n'
           '    try:\n'
           '        with open("/storage/emulated/0/DCIM/max_bot_course/tunnel.url",\n'
           '                  encoding="utf-8") as f:\n'
           '            base = f.read().strip().rstrip("/")\n'
           '    except OSError:\n'
           '        pass\n'
           '    link = (base if base else "http://127.0.0.1:8902") + "/t?token=" + token\n'
           '    send(chat_id, "Ссылка на тест (живёт 24 часа):\\n" + link)')
    open("main.py", "w", encoding="utf-8").write(src.replace(old, new))
    print("main.py: ссылка собирается из tunnel.url (fallback 127.0.0.1)")
PYEOF
python -m py_compile main.py && echo "eof13: main.py синтаксис OK"

cd "$COURSE"
sh manifest.sh
git add -A
git commit -q -m "Урок 13: публичная ссылка из tunnel.url (fallback 127.0.0.1). 21.12.2026" || true
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "урок-13-залит"
echo "== ЗАЛИТО: урок 13. Перезапусти main.py"
