#!/bin/sh
# eof15.sh -- урок 15: сертификат только в режиме экзамена (exam_<имя>.json)
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
cd "$COURSE"

if ls lessons/15_* 2>/dev/null | grep -q .; then
    echo "!! урок 15 уже занят: $(ls lessons/15_*)"
    exit 1
fi
cat > lessons/15_mybot_cert.md << 'MD'
# Урок 15. Сертификат: только за экзамен

## Принцип

Тренировка -- можно ошибаться и пересдавать сколько угодно, сертификат
за неё обесценил бы сам себя. Сертификат выдаётся только за экзамен:
банк с префиксом exam_ (exam_ot.json -- экзамен по охране труда),
и только за 100% результат.

## Как устроен сертификат

Страница результата после идеального прохождения экзамена получает
блок "СЕРТИФИКАТ": имя работника из MAX, название теста, балл,
номер (токен сессии -- он уже уникален), дата. Сертификат --
это HTML-страница: её можно сохранить и распечатать в PDF штатными
средствами браузера. Никаких внешних библиотек.

## Почему номер -- токен

Не выдумываем новую систему нумерации: токен сессии уникален,
хранится в results.json, значит сертификат можно проверить --
найди номер в results.json и увидишь его ответы. Проверяемость
важнее солидности.

## Практика

1. sh eof15.sh -- создаст exam_ot.json (2 вопроса, экзамен);
2. перезапусти web.py (менялся только он);
3. боту: "тест от" -- это теперь экзамен: пройди без ошибок,
   на странице результата появится блок СЕРТИФИКАТ;
4. ответь с одной ошибкой -- блока не будет: сертификат только за 100%;
5. сохрани страницу печати в PDF -- файл для работника готов.

## EOF урока: скрипт eof15.sh

    sh /storage/emulated/0/DCIM/max_bot_course/eof15.sh
MD
echo "== урок 15 создан"

cd ~/mybot
[ -f web.py ] && cp web.py web.py.bak8
python - <<'PYEOF'
import io
src = io.open("web.py", encoding="utf-8").read()
if "СЕРТИФИКАТ" in src:
    print("web.py: правки урока 15 уже стоят")
else:
    start = src.index("def page_result(")
    end = src.index("class H(BaseHTTPRequestHandler):")
    new_pr = '''def page_result(score, total, cert=None):
    mark = "зачёт" if score == total else "есть ошибки"
    body = "<h2>Результат: %d из %d — %s</h2>" % (score, total, mark)
    if cert:
        body += ("<div style='border:2px solid #333;padding:16px;"
                 "margin-top:12px'>"
                 "<p><b>СЕРТИФИКАТ</b></p>"
                 "<p>Выдан: <b>%s</b></p>"
                 "<p>Тест: %s</p>"
                 "<p>Результат: %d из %d (экзамен сдан на 100%%)</p>"
                 "<p>Номер: %s</p>"
                 "<p>Дата: %s</p>"
                 "<p>Проверка подлинности: номер ищется в results.json "
                 "проекта тестирования</p>"
                 "</div>"
                 "<p>Сохрани эту страницу (печать в PDF) -- это твой "
                 "сертификат.</p>") % (cert["name"] or "работник",
                                       cert["title"], score, total,
                                       cert["cid"], cert["when"])
    body += "<p>Статистику бот покажет по команде «стат».</p>"
    return ("<html><head><meta charset='utf-8'>"
            "<meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>Результат</title></head>"
            "<body style='font-family:sans-serif;max-width:560px;margin:24px auto'>"
            + body + "</body></html>")

'''
    src = src[:start] + new_pr + src[end:]
    old = ('        n = len(correct)\n'
           '        self._send(200, page_result(int(round(score * n)), n))')
    assert old in src
    src = src.replace(old, '''        n = len(correct)
        cert = None
        if exam and qs and score == 1.0:
            cert = {"name": sess.get("name") or "",
                    "title": title or quiz or "Тест",
                    "cid": token,
                    "when": time.strftime("%d.%m.%Y")}
        self._send(200, page_result(int(round(score * n)), n, cert))''')
    old = '"name": sess.get("name"), "token": token,'
    assert old in src
    src = src.replace(old, '"name": sess.get("name"), "token": token,\n'
                           '                             "exam": exam,')
    io.open("web.py", "w", encoding="utf-8").write(src)
    print("web.py: сертификат за экзамен на 100%")
PYEOF
python -m py_compile web.py && echo "eof15: web.py OK"

[ -f ~/mybot/data/exam_ot.json ] || cat > ~/mybot/data/exam_ot.json <<'Q'
{
  "title": "Охрана труда: экзамен",
  "questions": [
    {"q": "При пожаре первое действие работника...",
     "options": ["тушить самому без вызова", "сообщить и эвакуироваться по плану", "собрать вещи"],
     "correct": 1},
    {"q": "Работать на неисправном оборудовании...",
     "options": ["запрещено", "можно с осторожностью", "можно в обед"],
     "correct": 0}
  ]
}
Q
echo "eof15: exam_ot.json готов (экзамен, 2 вопроса)"

cd "$COURSE"
sh manifest.sh
git add -A
git commit -q -m "Урок 15: сертификат в режиме экзамена (exam_, 100%, блок на странице). 21.12.2026" || true
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "урок-15-залит"
echo "== ЗАЛИТО: урок 15. Перезапусти web.py"
