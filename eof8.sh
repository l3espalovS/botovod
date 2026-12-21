#!/bin/sh
# eof8.sh -- урок 12: статистика по пользователям (кто, когда, сколько)
# Ритуал: перед запуском -- sh codeshot.sh "перед-уроком-12"
set -e
COURSE=/storage/emulated/0/DCIM/max_bot_course
BOT=~/mybot
cd "$COURSE"

# --- 1. Урок 12 (номер проверяем grep'ом -- правило после конфликта 06/07) ---
if ls lessons/12_* 2>/dev/null | grep -q .; then
    echo "!! урок 12 уже занят: $(ls lessons/12_*). Стоп -- правь номер вручную"
    exit 1
fi
cat > lessons/12_mybot_stats.md << 'MD'
# Урок 12. Статистика по пользователям

Команда "стат" показывала одно число: сколько всего прохождений и
средний балл. Для учебного сервиса этого мало -- автору курса нужно
видеть каждого ученика: кто прошёл, сколько раз и с каким результатом.

## Откуда берётся имя

Имя уже приходит в каждом апдейте -- sender.name из MAX. Раньше мы
его выбрасывали: хранили только user_id. Теперь:

1. main.py при команде "тест" сохраняет имя в сессию (sessions.json);
2. web.py при записи результата переносит имя из сессии в результат
   (results.json);
3. "стат" группирует прохождения по user_id: имя, число прохождений,
   средний балл, время последнего.

## Обратная совместимость

Старые записи в results.json без имени показываются как "id NNN" --
новая схема читает старые данные, ничего не мигрируем насильно.

## Грабля манифеста: хэши считаются последними

При пересчёте MANIFEST хэши снимались ДО записи новых манифест-файлов
и до правки README -- проверка честно не сошла. Плюс чек-файл нельзя
включать в его собственную проверку: хэш файла нельзя знать до записи
(нет фиксированной точки). Правило: контрольные суммы -- всегда
последний шаг любого пакета правок.

## Конфиденциальность и границы

- имена могут совпадать -- ключ группировки user_id, имя лишь подпись;
- статистика видна тому, кто спросит у бота "стат" -- пока это только
  ваш чат; когда веб-слой выйдет наружу (урок про публикацию),
  доступ к статистике надо будет закрывать отдельно.
MD
echo "== урок 12 создан"

# --- 2. main.py: имя в сессию + cmd_stat с группировкой ---
cd "$BOT"
[ -f main.py ] && cp main.py main.py.bak5
python - <<'PYEOF'
import io
src = io.open("main.py", encoding="utf-8").read()
if '"name": name' in src:
    print("main.py: правки уже стоят")
else:
    old = 'def cmd_test(user_id, chat_id):'
    assert old in src
    src = src.replace(old, 'def cmd_test(user_id, chat_id, name=""):')
    old = '"created": int(time.time()), "expires": int(time.time()) + 86400,'
    assert old in src
    src = src.replace(old, '"name": name, "created": int(time.time()),\n'
                           '        "expires": int(time.time()) + 86400,')
    old = ('    user_id = msg.get("sender", {}).get("user_id")\n'
           '    chat_id = msg.get("recipient", {}).get("chat_id")')
    assert old in src
    src = src.replace(old, ('    user_id = msg.get("sender", {}).get("user_id")\n'
                            '    name = (msg.get("sender", {}).get("name") or "")\n'
                            '    chat_id = msg.get("recipient", {}).get("chat_id")'))
    old = '        cmd_test(user_id, chat_id)'
    assert old in src
    src = src.replace(old, '        cmd_test(user_id, chat_id, name)')
    start = src.index("def cmd_stat(chat_id):")
    end = src.index("def handle(msg):")
    new_stat = '''def cmd_stat(chat_id):
    path = os.path.join(DATA, "results.json")
    r = load(path, {"results": []})
    rows = r.get("results", [])
    if not rows:
        send(chat_id, "Пока ни одного прохождения.")
        return
    by_user = {}
    for x in rows:
        by_user.setdefault(x.get("user_id"), []).append(x)
    lines = ["Тестов пройдено: %d" % len(rows)]
    for uid, lst in sorted(by_user.items(), key=lambda kv: -len(kv[1])):
        scores = [x.get("score") for x in lst
                  if isinstance(x.get("score"), (int, float))]
        avg = ("%.0f%%" % (100.0 * sum(scores) / len(scores))) if scores else "--"
        name = next((x.get("name") for x in lst if x.get("name")), None) \\
            or ("id %s" % uid)
        when = max(x.get("when", 0) for x in lst)
        t = time.strftime("%d.%m %H:%M", time.localtime(when))
        lines.append("- %s: %d прохожд., средний %s, последний %s"
                     % (name, len(lst), avg, t))
    send(chat_id, "\\n".join(lines))

'''
    src = src[:start] + new_stat + src[end:]
    io.open("main.py", "w", encoding="utf-8").write(src)
    print("main.py: имя в сессию, cmd_stat группирует по пользователям")
PYEOF
python -m py_compile main.py && echo "eof8: main.py синтаксис OK"

# --- 3. web.py: имя переносится в результат ---
[ -f web.py ] && cp web.py web.py.bak5
python - <<'PYEOF'
import io
src = io.open("web.py", encoding="utf-8").read()
if '"name": sess.get("name")' in src:
    print("web.py: правка уже стоит")
else:
    old = '"user_id": sess.get("user_id"), "token": token,'
    assert old in src, "строка записи результата не найдена -- кидай grep -n results.append web.py"
    new = '"user_id": sess.get("user_id"),\n                             "name": sess.get("name"), "token": token,'
    src = src.replace(old, new)
    assert "QUESTIONS" not in src, "хвост старой переменной -- патч из урока 11 не применён?"
    io.open("web.py", "w", encoding="utf-8").write(src)
    print("web.py: имя переносится в результат")
PYEOF
python -m py_compile web.py && echo "eof8: web.py синтаксис OK"
echo "== ЗАЛИТО: урок 12. Перезапусти оба процесса: main.py и web.py"
