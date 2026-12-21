#!/bin/sh
# add_windows.sh -- Windows-путь для покупателя: INSTALL_WIN.md + правка START_HERE
set -e
cd "$(dirname "$0")"

cat > INSTALL_WIN.md << 'MD'
# Установка курса на Windows

Курс писался на Android в Termux, но всё, что ты будешь строить,
кроссплатформенно: Python-код и eof-скрипты работают на Windows
через bash из Git for Windows. Отдельный эмулятор Linux не нужен.

## 1. Установи Python

1. Скачай установщик с python.org (кнопка Download Python 3.x).
2. В первом окне установщика ОБЯЗАТЕЛЬНО поставь галочку
   "Add python.exe to PATH" -- без неё команды python не будут
   находиться. Дальше Install Now.
3. Проверка: открой PowerShell (Пуск -> набери powershell) и введи:

       py --version

   Должно напечатать версию (3.11 или новее). Если пишет "не является
   командой" -- переустанови с галочкой PATH.

## 2. Установи Git for Windows

1. Скачай с git-scm.com (Download for Windows), ставь кнопками
   Далее -- настройки по умолчанию подходят.
2. Вместе с git ставится Git Bash -- это и есть твой терминал
   на весь курс. Все команды курса (sh eof1.sh и т. д.) вводи
   именно в нём, не в PowerShell.

## 3. Разверни курс

1. Распакуй архив курса в папку БЕЗ пробелов и кириллицы в имени,
   например C:\\botovod (папка без пробелов избавит от целого класса
   ошибок с путями).
2. Открой эту папку в Проводнике, щёлкни правой кнопкой по пустому
   месту и выбери "Git Bash Here" -- откроется терминал уже внутри
   папки курса.

## 4. Проверь окружение

В открывшемся Git Bash:

    python --version
    sh --version
    sha256sum -c MANIFEST_CHECK.txt

Последняя команда -- проверка целостности файлов курса: каждая
строка должна закончиться словом OK. Слово FAILED на каком-то файле
означает, что архив побит при передаче -- скачай заново.

Шаг install.sh из START_HERE пропускай: он для Termux, на Windows
окружение уже готово.

## 5. Создай бота MAX (урок 01)

Урок 01 проводит через создание бота и получение токена. Файл
секрета создаётся руками:

    cd ~/mybot 2>/dev/null || mkdir -p ~/mybot && cd ~/mybot
    echo 'MAX_TOKEN = "ВСТАВЬТЕ_ТОКЕН"' > bot_secrets.py

Символ ~ в Git Bash -- это C:\\Users\\ТвоёИмя: у уроков и у тебя
пути совпадают по смыслу. Открой файл в любом редакторе (Блокнот
подойдёт, Notepad++ -- лучше) и вставь токен между кавычками.

## 6. Запуск бота: два окна

Боту нужны оба слоя одновременно -- открой два окна Git Bash:

- окно 1 (чат-слой):

      python ~/mybot/main.py

- окно 2 (веб-слой):

      python ~/mybot/web.py

Окна не закрывай: закрыл окно -- остановил слой, перезапусти командой.
Остановить слой без закрытия окна -- Ctrl+C, затем запуск заново.

Проверка веб-слоя: открой в браузере http://127.0.0.1:8902
(Chrome, Edge, Firefox -- любой).

## 7. Туннель и публичная ссылка (урок 13)

tunnel.sh и untunnel.sh запускаются из Git Bash в корне курса теми же
командами: sh tunnel.sh, sh untunnel.sh. Внешний адрес туннеля
открывается с любого устройства -- проверять удобно с телефона
через мобильный интернет, а не через Wi-Fi той же сети.

## 8. Частые грабли Windows

- "python не является командой" -- не поставил галочку PATH
  при установке; переустановка с галочкой лечит.
- Запустил eof-скрипт в PowerShell -- получил "sh: command not
  found"; работай в Git Bash.
- Сохранил правку в Блокноте и сломал кодировку -- в Блокноте
  при сохранении выбирай кодировку UTF-8; ещё лучше править код
  в VS Code или Notepad++.
- Антивирус спросил про python.exe, слушающий порт 8902 -- это
  твой веб-слой, разреши.

## 9. Где лежат файлы

Всё, что уроки называют ~/mybot, на Windows живёт в
C:\\Users\\ТвоёИмя\\mybot. В Git Bash оба пути работают --
пользуйся ~/mybot, как в уроках.
MD
echo "== INSTALL_WIN.md создан"

python - <<'PYW'
import io
src = io.open("START_HERE.txt", encoding="utf-8").read()
if "Windows" not in src:
    src = src.replace(
        "3. sh install.sh -- установка окружения (Termux).",
        "3. Termux: sh install.sh.  Windows: читать INSTALL_WIN.md\n"
        "   (Python + Git for Windows, работать в Git Bash),\n"
        "   install.sh на Windows не запускать.")
    io.open("START_HERE.txt", "w", encoding="utf-8").write(src)
    print("START_HERE: Windows-ветка добавлена")
else:
    print("START_HERE: уже есть")
PYW

# manifest.sh: исключение нового сборщика
python - <<'PYW2'
import io
src = io.open("manifest.sh", encoding="utf-8").read()
old = '"fix_pkg_check.sh", "make_buyer.sh"}'
if old in src and "add_windows.sh" not in src:
    io.open("manifest.sh", "w", encoding="utf-8").write(
        src.replace(old, '"fix_pkg_check.sh", "make_buyer.sh", "add_windows.sh"}'))
    print("manifest.sh: add_windows.sh исключён")
else:
    print("manifest.sh: уже учтено")
PYW2

sh manifest.sh
git add -A
git commit -q -m "INSTALL_WIN.md: развёрнутый Windows-путь (Git Bash, PATH, два окна); START_HERE с веткой Windows. 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"

# пересборка пакета тем же make_buyer.sh
sh make_buyer.sh
echo "== ГОТОВО: пакет v1.1 с Windows-инструкцией"
