# Урок 5. Чат-слой: бот в MAX

Третья часть анатомии. Веб-слой уже умеет показывать тест — теперь
научим бота выдавать на него ссылку. Чат-слой живёт в `main.py`.

## Что делает чат-слой

- держит связь с API MAX и забирает новые сообщения;
- распознаёт команды («тест», «стат», «помощь»);
- создаёт сессию теста и отправляет ссылку;
- отвечает на «стат» сводкой из `results.json`.

## Каркас main.py

Токен бота хранится в `bot_secrets.py` — файл создаётся один раз
на устройстве, в чат и в код никогда не вставляется.

```python
# main.py — каркас чат-слоя
import json, os, secrets, time
import urllib.request
from bot_secrets import MAX_TOKEN
from data import atomic_write, load_or_default

API = "https://botapi.max.ru"
DIR = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(DIR, "data")

def api_get(path):
    req = urllib.request.Request(
        "%s%s?access_token=%s" % (API, path, MAX_TOKEN))
    with urllib.request.urlopen(req, timeout=40) as r:
        return json.loads(r.read().decode())

def send(chat_id, text):
    body = json.dumps({"text": text}).encode()
    req = urllib.request.Request(
        "%s/messages?access_token=%s&chat_id=%s"
        % (API, MAX_TOKEN, chat_id),
        data=body, method="POST",
        headers={"Content-Type": "application/json"})
    urllib.request.urlopen(req, timeout=20)

def sessions():
    return load_or_default(os.path.join(DATA, "sessions.json"),
        {"sessions": []})
```

## Длинный опрос

Бот не проверяет почту каждые три секунды — он вешает трубку
и ждёт звонка. Это длинный опрос: запрос `updates` висит до 30
секунд, и сервер сам отвечает, когда появляется сообщение.

```python
def loop():
    cursor = ""
    while True:
        try:
            url = "/updates?timeout=30"
            if cursor:
                url += "&cursor=" + cursor
            data = api_get(url)
            for u in data.get("updates", []):
                cursor = u.get("update_id", cursor)
                if u["update_type"] == "message_created":
                    msg = u["payload"]["message"]
                    handle(msg)
        except Exception as e:
            print("нет связи, ждём:", e)
            time.sleep(5)
```

## Сессия: мост между чатом и вебом

Когда игрок пишет «тест», бот делает три вещи:

1. генерирует токен: `secrets.token_hex(8)` — 16 символов;
2. пишет запись в `sessions.json`;
3. отправляет ссылку `http://твой-адрес:8902/t?token=...`.

```python
def cmd_test(user_id, chat_id):
    token = secrets.token_hex(8)
    s = sessions()
    s["sessions"].append({
        "token": token,
        "user_id": user_id,
        "chat_id": chat_id,
        "created": int(time.time()),
        "expires": int(time.time()) + 86400,
        "answers": {}
    })
    atomic_write(os.path.join(DATA, "sessions.json"), s)
    send(chat_id, "Ссылка на тест (живёт 24 часа):\n"
        "http://127.0.0.1:8902/t?token=%s" % token)
```

Запись в сессию идёт через `atomic_write()` из урока 3 — мост между
слоями опирается на тот же паттерн, что и всё остальное.

## Связка в одну сторону

Обрати внимание на асимметрию:

- чат -> веб: ссылка с токеном;
- веб -> чат: ничего.

Веб никогда не звонит боту сам. Игрок завершил тест — результаты
легли в `results.json`, а бот покажет их только когда ему напишут
«стат». Так проще, надёжнее и не нужен второй канал связи.

## Команда «тест» в чате

Как выглядит диалог с ботом:

![Диалог с ботом в MAX](mock_chat.png)

Сверху вниз: игрок пишет «тест», бот отвечает карточкой — тема,
число вопросов и ссылка. Ссылка как кнопка, потому что её должно
быть удобно нажать одним пальцем: в MAX она и есть ссылка-кнопка.
Ответ на «А сколько я набрал?» — честный: пока ни одного, статистика
обновится после прохождения.

## Правило трёх проверок, часть третья

Веб ты уже умеешь проверять без бота (урок 4). Чат-слой проверяем
без веба: запусти `main.py` и напиши боту «тест» в MAX. Бот должен
ответить ссылкой — даже если веб ещё не запущен. Если ответ пришёл,
чат-слой живёт. Только потом соединяем оба.

## Практика

1. Заведи `bot_secrets.py` с одной строкой
   `MAX_TOKEN = "твой-токен"` и добавь его в игнор, если проект
   попадёт в git.
2. Запусти каркас и проверь «тест»: сессия должна появиться
   в `sessions.json` — открой файл и убедись.
3. Напиши команду «стат»: она читает `results.json` и отвечает
   строкой «тестов: N, средний балл: X%».

## Итог

- Чат-слой: long-poll, команды, выдача ссылки.
- Сессия — мост чат -> веб, запись атомарна.
- Веб -> чат связи нет: бот читает только по команде.

Следующий урок — 6 «Собираем всё вместе»: запуск всех трёх частей,
проверка сквозного сценария и честный тест на двух устройствах.
