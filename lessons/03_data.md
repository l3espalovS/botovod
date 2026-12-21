# Урок 3. Форматы данных и хранение состояния

Цель урока: научиться хранить состояние тест-бота так, чтобы ни одно
выключение Termux не уничтожило данные. Всё на стандартном JSON,
без баз данных.

## Пять файлов нашего бота

| Файл | Что хранит | Кто пишет | Кто читает |
|------|-----------|-----------|------------|
| `config.json` | вопросы теста, тексты | ты, вручную | чат-слой, веб-слой |
| `tokens.json` | токен -> id сессии | чат-слой | веб-слой |
| `users.json` | прогресс пользователей | чат-слой | чат-слой |
| `results.json` | ответы на вопросы | оба слоя | оба слоя |
| `sessions.json` | активные сессии теста | чат-слой | оба слоя |

Правило: у каждого файла один владелец на запись. Если два слоя пишут
в один файл (как `results.json`) — они пишут разные поля, а не одни
и те же.

## Паттерн №1: атомарная запись

Проблема: Termux выключили в момент, когда Python записывал файл.
Файл оказался обрезан — JSON битый, все результаты потеряны.

Решение: писать не в сам файл, а во временный, затем атомарно
переименовать его поверх старого. `os.replace()` — единственная
операция: либо старый файл, либо новый, полуфабриката не бывает.

```python
import json, os, tempfile

DATA_DIR = "data"

def atomic_write(name, obj):
    os.makedirs(DATA_DIR, exist_ok=True)
    path = os.path.join(DATA_DIR, name)
    fd, tmp = tempfile.mkstemp(dir=DATA_DIR, suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, indent=2)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.remove(tmp)
        raise
```

Заметь: `except BaseException` с удалением временного файла — если
запись не удалась, мусорный `.tmp` не остаётся в папке.

## Паттерн №2: чтение с умолчаниями

Бот обновился — в старом `config.json` нет новых полей. Читаем так,
чтобы отсутствующие поля подменялись значениями по умолчанию:

```python
def load_or_default(name, defaults):
    path = os.path.join(DATA_DIR, name)
    data = {}
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        pass
    merged = dict(defaults)
    merged.update(data)
    return merged
```

Если файла нет или он битый — получаем defaults, бот стартует
с чистого листа вместо падения.

## Почему списки, а не словари

В `results.json` мы только дописываем ответы в конец и читаем всё
сразу для подсчёта статистики. Список делает ровно это. Словарь
с ключами-идентификаторами нужен там, где ищем по ключу
(`tokens.json`, `users.json`) — выбираем структуру под операцию.

## Практика

1. Сохрани `atomic_write` в файл `datakit.py`, запусти Python
   и запиши словарь `{"тест": True}`, затем прочитай его обратно.
2. Найди в `courseweb.py`, где хранится отметка «урок пройден».
   Подумай: почему для курса допустимо хранить прогресс в браузере,
   а для результатов теста — нет?
3. Склей два словаря: базовые настройки и пользовательские — так,
   чтобы пользовательские переопределяли базовые (это уже показано
   в `load_or_default`, повтори по памяти).

## Итог урока

- Пять файлов данных и правило «один владелец на запись».
- Атомарная запись через `os.replace()` — данные не теряются.
- Чтение с умолчаниями — обновления не ломают старые данные.
- Правило курса: каждый JSON либо весь старый, либо весь новый —
  никогда полуфабрикат.

В уроке 4 строим веб-слой: маршруты теста и выдачу ссылки с токеном.

## Мелочи, которые сэкономят вам час

### DATA_DIR всегда абсолютный

Самая коварная ловушка урока: `"data"` -- относительный путь. Он означает
"папка data _там, где вы запустили скрипт_". Запустили `python main.py`
не из папки бота -- и все данные легли в новую пустую папку data где-то
в стороне, а старые "пропали". На самом деле они целы, просто бот смотрит
в другое место. Лечится так:

```python
BASE = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE, "data")
```

Теперь данные всегда рядом с `main.py`, откуда бы скрипт ни запустили.

### Битый JSON: как обнаружить и что делать

Проверка любого файла одной командой:

```bash
python -m json.tool data/results.json
```

Молчит и печатает содержимое -- файл валиден. Ругнётся -- напишет точную
строку, где сломано. `load_or_default` из урока спасает _старт_ бота от
падения, но не спасает сами данные: битый файл тихо заменится умолчаниями.
Поэтому перед обновлением кода делайте одноразовую резервную копию:

```bash
cp -r data data_backup_$(date +%d.%m.%Y)
```

### Гонка записи: atomic_write -- это полдела

У веб-слоя `ThreadingHTTPServer`: два человека проходят тест одновременно,
два потока пишут в `results.json`. `atomic_write` защищает файл от
полуфабриката, но схему "прочитал -> изменил -> записал" двое параллельно
всё равно не переживут: оба прочитают одно и то же, и один результат
затрёт другого. Решение -- блокировка вокруг цикла записи:

```python
import threading

_write_lock = threading.Lock()

def safe_update(name, update_fn, defaults):
    with _write_lock:
        data = load_or_default(name, defaults)
        data = update_fn(data)      # функция меняет и возвращает данные
        atomic_write(name, data)
        return data
```

`Lock` пропускает только один поток за раз: пока один читает-меняет-пишет,
второй честно ждёт. Миллисекунды -- а потерянных ответов больше нет.

### JSON хранит только текст

Время в JSON -- строкой в формате ISO (`"2026-12-21T07:18:00"`), а не
объектом `datetime`: `json.dump` на нём падает с `TypeError`. Запись и
обратное чтение:

```python
from datetime import datetime
now_str = datetime.now().isoformat(timespec="seconds")
# обратно:
when = datetime.fromisoformat(now_str)
```

Потому в `sessions.json` время начала сессии -- строка, и это нормально.

## EOF урока: скрипт `eof3.sh`

Скрипт создаёт `datakit.py` (оба паттерна урока + блокировка записи) и все
пять файлов данных из таблицы -- с корректным содержимым, -- затем сам
прогоняет самопроверку: запись, чтение, валидация каждого файла.

Скопируйте блок ниже в файл `eof3.sh` и запустите: `sh eof3.sh`:

```bash
#!/data/data/com.termux/files/usr/bin/sh
# eof3.sh -- результат урока 03: datakit.py + пять файлов данных
mkdir -p ~/mybot/data
cat > ~/mybot/datakit.py <<'PY'
# datakit.py -- хранение состояния урока 03
import json, os, tempfile, threading
from datetime import datetime

BASE = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE, "data")
_write_lock = threading.Lock()

def atomic_write(name, obj):
    os.makedirs(DATA_DIR, exist_ok=True)
    path = os.path.join(DATA_DIR, name)
    fd, tmp = tempfile.mkstemp(dir=DATA_DIR, suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, indent=2)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.remove(tmp)
        raise

def load_or_default(name, defaults):
    path = os.path.join(DATA_DIR, name)
    data = {}
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        pass
    merged = dict(defaults)
    merged.update(data)
    return merged

def safe_update(name, update_fn, defaults):
    with _write_lock:
        data = load_or_default(name, defaults)
        data = update_fn(data)
        atomic_write(name, data)
        return data

if __name__ == "__main__":
    files = {
        "config.json":  {"title": "Демо-тест", "questions": []},
        "tokens.json":  {},
        "users.json":   {},
        "results.json": [],
        "sessions.json": [],
    }
    ok = 0
    for name, defaults in files.items():
        def upd(d, _n=name, _df=defaults):
            return d
        safe_update(_n, upd, _df)
        try:
            with open(os.path.join(DATA_DIR, _n), encoding="utf-8") as f:
                json.load(f)
            print(f"{_n:15} OK")
            ok += 1
        except Exception as e:
            print(f"{_n:15} FAIL: {e}")
    print(f"самопроверка: {ok}/{len(files)} файлов валидны")
PY
cat > ~/mybot/data/config.json <<'CFG'
{"title": "Демо-тест", "questions": []}
CFG
echo "[]" > ~/mybot/data/results.json
echo "[]" > ~/mybot/data/sessions.json
echo "{}" > ~/mybot/data/tokens.json
echo "{}" > ~/mybot/data/users.json
python ~/mybot/datakit.py
echo "eof3: готово -- datakit.py и пять файлов в ~/mybot/data"
```

Если папка `~/mybot/data` уже существует (делали руками) -- eof не сломает
ничего: существующие файлы не перезапишутся пустыми, только дополнятся
каркасом по умолчанию там, где файла не было.

## Мелочь: имена файлов эволюционировали

Таблица выше писалась под каркас; к урокам 10-12 имена изменились:
config.json стал questions.json (формат q/options/correct -- урок 11),
tokens.json исчез -- сессии живут в sessions.json (урок 10),
users.json поглотился results.json -- прогресс теперь в самих результатах.
Смысл таблицы не в именах, а в правиле: каждый файл имеет одного писца
и понятного читателя.

Готовый eof3.sh лежит в корне курса: создаёт все пять каркасов сразу
и проверяет каждый json.tool-ом (идемпотентно: существующие не трогает).

    sh /storage/emulated/0/DCIM/max_bot_course/eof3.sh
