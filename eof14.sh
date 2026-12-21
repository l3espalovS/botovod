#!/bin/sh
# eof14.sh -- урок 14: несколько тестов ("тест", "тест от" -- разные банки)
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
cd "$COURSE"

if ls lessons/14_* 2>/dev/null | grep -q .; then
    echo "!! урок 14 уже занят: $(ls lessons/14_*)"
    exit 1
fi
cat > lessons/14_mybot_multi.md << 'MD'
# Урок 14. Несколько тестов: разные банки

## Задача

Один бот -- много тестов: охране труда один банк, ПДД другой, а
по курсу ботоводства третий. Команда "тест" отдаёт тест по умолчанию,
"тест от" -- банк из файла questions_ot.json.

## Файлы банков

- questions.json -- тест по умолчанию;
- questions_<имя>.json -- именованный тест (например, questions_ot.json);
- exam_<имя>.json -- экзамен, резервируем имя под урок 15.

Формат одинаков: {"title": "...", "questions": [...]}. cmd_test перед
созданием сессии проверяет, что файл существует, -- иначе отвечает
списком доступных тестов. Сессия запоминает поле quiz, веб-слой
по нему выбирает банк. В результатах появится имя теста -- статистика
не перепутает разные тесты.

## Правило

Не пиши разные тесты разным кодом. Один код, разные данные -- это
тот же принцип, что и в уроке 11: банк -- данные, а не программа.

## Практика

1. sh eof14.sh -- создаст банк questions_ot.json (охрана труда);
2. перезапусти main.py и web.py;
3. боту: "тест от" -- получи ссылку на тест по охране труда,
   пройди его, "стат" -- прохождения разных тестов не смешались;
4. боту: "тест пдд" -- бот ответит "Тест не найден" со списком
   доступных: защита от опечаток работает.

## EOF урока: скрипт eof14.sh

    sh /storage/emulated/0/DCIM/max_bot_course/eof14.sh
MD
echo "== урок 14 создан"

cd ~/mybot
[ -f main.py ] && cp main.py main.py.bak7
python - <<'PYEOF'
import io
src = io.open("main.py", encoding="utf-8").read()
if '"quiz": quiz' in src:
    print("main.py: правки урока 14 уже стоят")
else:
    old = 'def cmd_test(user_id, chat_id, name=""):'
    assert old in src
    src = src.replace(old, 'def cmd_test(user_id, chat_id, name="", quiz=""):')
    old = '"name": name, "created": int(time.time()),'
    assert old in src
    src = src.replace(old, '"name": name, "quiz": quiz or "default",\n'
                           '        "created": int(time.time()),')
    old = '    token = secrets.token_hex(8)'
    assert old in src
    src = src.replace(old, old + '''
    if quiz:
        has = any(os.path.exists(os.path.join(DATA, p))
                  for p in ("questions_%s.json" % quiz, "exam_%s.json" % quiz))
        if not has:
            avail = sorted(set(
                [f[len("questions_"):-5] for f in os.listdir(DATA)
                 if f.startswith("questions_")]
                + [f[len("exam_"):-5] for f in os.listdir(DATA)
                   if f.startswith("exam_")]))
            send(chat_id, "Тест '%s' не найден. Есть: %s"
                 % (quiz, ", ".join(avail) or "ничего"))
            return''')
    old = 'send(chat_id, "Ссылка на тест (живёт 24 часа):\\n" + link)'
    assert old in src
    src = src.replace(old,
        'send(chat_id, "Ссылка на тест" + (" \'%s\'" % quiz if quiz else "")\n'
        '        + " (живёт 24 часа):\\n" + link)')
    old = ('    if text in ("тест", "/тест", "test"):\n'
           '        cmd_test(user_id, chat_id, name)')
    assert old in src
    src = src.replace(old,
        '    if text in ("тест", "/тест", "test") or text.startswith(("тест ", "/тест ")):\n'
        '        parts = text.split(None, 1)\n'
        '        quiz = parts[1].strip() if len(parts) > 1 else ""\n'
        '        cmd_test(user_id, chat_id, name, quiz)')
    io.open("main.py", "w", encoding="utf-8").write(src)
    print("main.py: именованные тесты")
PYEOF
python -m py_compile main.py && echo "eof14: main.py OK"

[ -f web.py ] && cp web.py web.py.bak7
python - <<'PYEOF'
import io
src = io.open("web.py", encoding="utf-8").read()
if 'def load_bank(quiz' in src:
    print("web.py: правки урока 14 уже стоят")
else:
    start = src.index("def load_bank():")
    end = src.index("def atomic_write")
    new_bank = '''def load_bank(quiz=""):
    # банк читается при каждом запросе: правки действуют сразу,
    # без перезапуска web.py. Именованный тест -- questions_<имя>.json,
    # экзамен -- exam_<имя>.json (сертификат -- урок 15).
    exam, title = False, ""
    if quiz:
        p = os.path.join(DATA, "exam_%s.json" % quiz)
        if os.path.exists(p):
            exam = True
        else:
            p = os.path.join(DATA, "questions_%s.json" % quiz)
    else:
        p = os.path.join(DATA, "questions.json")
    qs = []
    try:
        with open(p, encoding="utf-8") as f:
            bank = json.load(f)
        title = bank.get("title", "")
        qs = bank.get("questions", [])
        if not (qs and all(isinstance(q.get("correct"), int) and
                           q.get("options") for q in qs)):
            qs = []
    except (FileNotFoundError, json.JSONDecodeError):
        pass
    if not qs:
        qs, title = FALLBACK, ""
    return qs, exam, title

'''
    src = src[:start] + new_bank + src[end:]
    old = 'def page_form(token, error=""):'
    assert old in src
    src = src.replace(old, 'def page_form(token, error="", quiz=""):')
    old = ('    bank = load_bank()\n'
           '    for i, (text, opts) in enumerate([(q["q"], q["options"]) for q in bank]):')
    assert old in src
    src = src.replace(old,
        '    qs, _, _ = load_bank(quiz)\n'
        '    for i, (text, opts) in enumerate([(q["q"], q["options"]) for q in qs]):')
    old = '                self._send(200, page_form(token))'
    assert old in src
    src = src.replace(old,
        '                self._send(200, page_form(token, quiz=sess.get("quiz", "")))')
    old = '        n = int(self.headers.get("Content-Length", 0))'
    assert old in src
    src = src.replace(old, '        quiz = sess.get("quiz", "")\n' + old)
    old = '        for i in range(len(load_bank())):'
    assert old in src
    src = src.replace(old, '        qs, exam, title = load_bank(quiz)\n'
                           '        for i in range(len(qs)):')
    old = ('        bank = load_bank()\n'
           '        correct = [q["correct"] for q in bank]')
    assert old in src
    src = src.replace(old, '        correct = [q["correct"] for q in qs]')
    io.open("web.py", "w", encoding="utf-8").write(src)
    print("web.py: банк выбирается по quiz сессии")
PYEOF
python -m py_compile web.py && echo "eof14: web.py OK"

mkdir -p ~/mybot/data
[ -f ~/mybot/data/questions_ot.json ] || cat > ~/mybot/data/questions_ot.json <<'Q'
{
  "title": "Охрана труда: вводный",
  "questions": [
    {"q": "Средства индивидуальной защиты выдаются работнику...",
     "options": ["бесплатно", "за плату", "в аренду"], "correct": 0},
    {"q": "Обнаружил неисправность станка. Что делать?",
     "options": ["работать осторожно", "сообщить руководителю и не работать", "починить самому"],
     "correct": 1},
    {"q": "Повторный инструктаж на рабочем месте проводится...",
     "options": ["раз в год", "раз в 5 лет", "не проводится"], "correct": 0}
  ]
}
Q
echo "eof14: банк questions_ot.json готов (3 вопроса)"

cd "$COURSE"
sh manifest.sh
git add -A
git commit -q -m "Урок 14: именованные тесты (questions_<имя>.json), банк охраны труда. 21.12.2026" || true
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "урок-14-залит"
echo "== ЗАЛИТО: урок 14. Перезапусти main.py и web.py"
