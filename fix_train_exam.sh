#!/bin/sh
# fix_train_exam.sh -- "тренировка" vs "тест": раздельные режимы + баг quiz=default
set -e
cd "$(dirname "$0")"

cd ~/mybot
[ -f main.py ] && cp main.py main.py.bak9
python - <<'PYEOF'
import io
src = io.open("main.py", encoding="utf-8").read()
if '"mode": mode' in src:
    print("main.py: правки уже стоят")
else:
    old = 'def cmd_test(user_id, chat_id, name="", quiz=""):'
    assert old in src
    src = src.replace(old, 'def cmd_test(user_id, chat_id, name="", quiz="", mode="train"):')
    old = '"name": name, "quiz": quiz or "default",\n        "created": int(time.time()),'
    assert old in src
    src = src.replace(old, '"name": name, "quiz": quiz, "mode": mode,\n'
                           '        "created": int(time.time()),')
    old = ('    if text in ("тест", "/тест", "test") or text.startswith(("тест ", "/тест ")):\n'
           '        parts = text.split(None, 1)\n'
           '        quiz = parts[1].strip() if len(parts) > 1 else ""\n'
           '        cmd_test(user_id, chat_id, name, quiz)')
    assert old in src
    src = src.replace(old,
        '    if text in ("тест", "/тест", "test", "тренировка") or text.startswith(\n'
        '            ("тест ", "/тест ", "тренировка ")):\n'
        '        cmd, _, rest = text.partition(" ")\n'
        '        quiz = rest.strip() if rest else ""\n'
        '        mode = "exam" if cmd in ("тест", "/тест", "test") else "train"\n'
        '        cmd_test(user_id, chat_id, name, quiz, mode)')
    old = 'send(chat_id, "Команды: тест -- получить ссылку, стат -- статистика.")'
    assert old in src
    src = src.replace(old,
        'send(chat_id, "Команды:\\n"\n'
        '        "тренировка [имя] -- тест для обучения (ошибки можно исправлять)\\n"\n'
        '        "тест [имя] -- экзамен: банк exam_<имя>, сертификат за 100%\\n"\n'
        '        "стат -- статистика")')
    io.open("main.py", "w", encoding="utf-8").write(src)
    print("main.py: тренировка/экзамен раздельно, баг default устранён")
PYEOF
python -m py_compile main.py && echo "fix: main.py OK"

[ -f web.py ] && cp web.py web.py.bak9
python - <<'PYEOF'
import io
src = io.open("web.py", encoding="utf-8").read()
if 'mode="train"' in src:
    print("web.py: правки уже стоят")
else:
    start = src.index("def load_bank(quiz")
    end = src.index("def atomic_write")
    new_bank = '''def load_bank(quiz="", mode="train"):
    # режимы: "train" -- тренировка (questions[_имя].json),
    # "exam" -- экзамен (exam_<имя>.json, если есть). "default" -- артефакт
    # старой схемы, читаем как пустое имя. Банк читается при каждом запросе.
    if quiz == "default":
        quiz = ""
    exam, title = False, ""
    if quiz and mode == "exam":
        p = os.path.join(DATA, "exam_%s.json" % quiz)
        if os.path.exists(p):
            exam = True
        else:
            p = os.path.join(DATA, "questions_%s.json" % quiz)
    elif quiz:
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
    old = 'def page_form(token, error="", quiz=""):'
    assert old in src
    src = src.replace(old, 'def page_form(token, error="", quiz="", mode="train"):')
    old = '    qs, _, _ = load_bank(quiz)\n'
    assert old in src
    src = src.replace(old, '    qs, _, _ = load_bank(quiz, mode)\n')
    old = 'self._send(200, page_form(token, quiz=sess.get("quiz", "")))'
    assert old in src
    src = src.replace(old,
        'self._send(200, page_form(token, quiz=sess.get("quiz", ""),\n'
        '                                          mode=sess.get("mode", "train")))')
    old = '        quiz = sess.get("quiz", "")\n'
    assert old in src
    src = src.replace(old,
        '        quiz = sess.get("quiz", "")\n'
        '        mode = sess.get("mode", "train")\n')
    old = '        qs, exam, title = load_bank(quiz)\n'
    assert old in src
    src = src.replace(old, '        qs, exam, title = load_bank(quiz, mode)\n')
    io.open("web.py", "w", encoding="utf-8").write(src)
    print("web.py: банк выбирается по quiz+mode")
PYEOF
python -m py_compile web.py && echo "fix: web.py OK"

cd /storage/emulated/0/DCIM/max_bot_course
python - <<'PYEOF'
import io

def sub(path, old, new):
    src = io.open(path, encoding="utf-8").read()
    if old in src:
        io.open(path, "w", encoding="utf-8").write(src.replace(old, new))
        print("  %s: поправлено" % path)
    else:
        print("  %s: не найдено (проверь руками)" % path)

sub("lessons/14_mybot_multi.md",
    '''3. боту: "тест от" -- получи ссылку на тест по охране труда,
   пройди его, "стат" -- прохождения разных тестов не смешались;
4. боту: "тест пдд" -- бот ответит "Тест не найден" со списком
   доступных: защита от опечаток работает.''',
    '''3. боту: "тренировка от" -- получи ссылку на тест по охране труда
   (3 вопроса), пройди его, "стат" -- прохождения разных тестов
   не смешались;
4. боту: "тренировка пдд" -- бот ответит "Тест не найден" со списком
   доступных: защита от опечаток работает;
5. команда "тест" -- это экзамен: с уроком 15 она смотрит
   сначала в exam_<имя>.json. Тренировка и экзамен -- разные команды,
   чтобы сертификат не доставался зря.''')
PYEOF

python - <<'PYEOF'
import io

def sub(path, old, new):
    src = io.open(path, encoding="utf-8").read()
    if old in src:
        io.open(path, "w", encoding="utf-8").write(src.replace(old, new))
        print("  %s: поправлено" % path)
    else:
        print("  %s: не найдено (проверь руками)" % path)

sub("lessons/16_mybot_final.md",
    '''5. "тест от" -> 3 вопроса -> "стат" разделяет тесты;
   "тест пдд" -> "Тест не найден" со списком;
6. "тест от" без ошибок -> СЕРТИФИКАТ на странице.''',
    '''5. "тренировка от" -> 3 вопроса -> "стат" разделяет тесты;
   "тренировка пдд" -> "Тест не найден" со списком;
6. "тест от" (экзамен) -> без ошибок -> СЕРТИФИКАТ на странице;
   с одной ошибкой -- блока нет.''')
PYEOF

sh manifest.sh
git add -A
git commit -q -m "Разделение режимов: 'тренировка' (questions_) и 'тест' (exam_); баг quiz=default устранён; уроки 14/16 согласованы. 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "тренировка-и-экзамен-раздельно"
echo "== ГОТОВО: перезапусти main.py и web.py"
