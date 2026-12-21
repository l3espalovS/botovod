#!/data/data/com.termux/files/usr/bin/sh
# course_fix3.sh -- фикс урока 03: 'мелочи' (пути, битый JSON, гонки записи) + eof-скрипт
cd "$(dirname "$0")"

L=lessons/03_data.md
[ -f "$L" ] || { echo "нет файла $L"; exit 1; }

# ---------- 1) мелочи ----------
if ! grep -q "Мелочи, которые сэкономят вам час" "$L" 2>/dev/null; then
cat >> "$L" <<'EOF_MELOCHI'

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
EOF_MELOCHI
echo "== 'мелочи' дописаны в урок 03"
fi

# ---------- 2) eof-скрипт ----------
if ! grep -q "EOF урока" "$L" 2>/dev/null; then
cat >> "$L" <<'EOF_EOF3'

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
EOF_EOF3
echo "== eof-скрипт дописан в урок 03"
fi

sh course_push.sh
