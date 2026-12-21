#!/bin/sh
# eof7.sh -- банк вопросов: тест собирается из data/questions.json
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
BOT=~/mybot
cd "$COURSE"
mkdir -p lessons

# --- 1. Урок 07 ---
if [ ! -f lessons/07_bank.md ]; then
cat > lessons/07_bank.md << 'MD'
# Урок 7. Банк вопросов: тест без правки кода

До этого вопросы зашиты в web.py: добавил вопрос -- отредактировал код,
перезапустил. Переносим вопросы в data/questions.json: веб читает банк
при каждом запросе, правка файла действует сразу, перезапуск не нужен.

## Формат банка

    {
      "questions": [
        {"q": "Текст вопроса", "options": ["вар.1", "вар.2", "вар.3"],
         "correct": 1},
        ...
      ]
    }

correct -- номер правильного варианта (с нуля). Вариантов может быть
сколько угодно, вопросов тоже.

## Как это работает

load_bank() читает data/questions.json при каждом заходе на страницу.
Файл битый или отсутствует -- используем встроенный запасной банк:
тест продолжает работать, а не падает. Правило урока: данные, которые
меняет пользователь, храним снаружи кода и всегда держим запасной
вариант на случай испорченного файла.

Грабля-родственник из урока 6: битый JSON в банке не должен ронять
весь веб-слой -- потому и fallback.
MD
echo "== урок 07 создан"
fi

# --- 2. data/questions.json: стартовый банк (если ещё нет) ---
if [ ! -f "$BOT/data/questions.json" ]; then
cat > "$BOT/data/questions.json" << 'JSON'
{
  "questions": [
    {"q": "Зачем боту токен в отдельном файле bot_secrets.py?",
     "options": ["Так требует MAX", "Чтобы секрет не попал в git", "Для скорости"],
     "correct": 1},
    {"q": "Что делает .gitignore в проекте бота?",
     "options": ["Ускоряет git", "Скрывает файлы от git (секреты, data/)", "Чистит кэш"],
     "correct": 1},
    {"q": "Что вернул сервер при устаревшем способе передачи токена?",
     "options": ["401 Unauthorized", "200 OK", "404 Not Found"],
     "correct": 0}
  ]
}
JSON
echo "== банк вопросов создан"
fi

# --- 3. web.py v2: банк из файла ---
cd "$BOT"
[ -f web.py ] && cp web.py web.py.bak3
python - <<'PYEOF'
import io
src = io.open("web.py", encoding="utf-8").read()
start = src.index("QUESTIONS = [")
end = src.index("CORRECT = [1, 1, 0]")
end = src.index("\n", end) + 1
block = '''FALLBACK = [
    {"q": "Зачем боту токен в отдельном файле bot_secrets.py?",
     "options": ["Так требует MAX", "Чтобы секрет не попал в git", "Для скорости"],
     "correct": 1},
    {"q": "Что делает .gitignore в проекте бота?",
     "options": ["Ускоряет git", "Скрывает файлы от git (секреты, data/)", "Чистит кэш"],
     "correct": 1},
    {"q": "Что вернул сервер при устаревшем способе передачи токена?",
     "options": ["401 Unauthorized", "200 OK", "404 Not Found"],
     "correct": 0},
]

def load_bank():
    # банк читается при каждом запросе: правка questions.json
    # действует сразу, без перезапуска web.py
    path = os.path.join(DATA, "questions.json")
    try:
        with open(path, encoding="utf-8") as f:
            bank = json.load(f)
        qs = bank.get("questions", [])
        if qs and all(isinstance(q.get("correct"), int) and
                      q.get("options") for q in qs):
            return qs
    except (FileNotFoundError, json.JSONDecodeError):
        pass
    return FALLBACK
'''
src = src[:start] + block + src[end:]
old_score = "        score = sum(1 for a, c in zip(answers, CORRECT) if a == c) / float(len(QUESTIONS))"
new_score = """        bank = load_bank()
        correct = [q["correct"] for q in bank]
        score = sum(1 for a, c in zip(answers, correct) if a == c) / float(len(correct))"""
assert old_score in src
src = src.replace(old_score, new_score)
old_form = "    for i, (text, opts) in enumerate(QUESTIONS):"
new_form = """    bank = load_bank()
    for i, (text, opts) in enumerate([(q["q"], q["options"]) for q in bank]):"""
assert old_form in src
src = src.replace(old_form, new_form)
old_len = "        for i in range(len(QUESTIONS)):"
new_len = "        for i in range(len(load_bank())):"
assert old_len in src
src = src.replace(old_len, new_len)
io.open("web.py", "w", encoding="utf-8").write(src)
print("web.py: банк вопросов подключён")
PYEOF
python -m py_compile web.py && echo "eof7: web.py синтаксис OK"

# --- 4. git ---
cd "$COURSE"
git add -A
git commit -q -m "Урок 7: банк вопросов в data/questions.json, веб читает банк с fallback. 21.12.2026" || true
if git remote | grep -q .; then
    git push || echo "== push не прошёл, файлы сохранены локально"
else
    echo "== remote не настроен: сохранено локально"
fi
echo "== ЗАЛИТО: урок 7"
