#!/bin/sh
# make_buyer.sh -- пакет для покупателя: из git, переносимый, без секретов и мусора
set -e
cd "$(dirname "$0")"

# --- 1) eof-скрипты: динамический COURSE вместо жёсткого пути автора ---
python - <<'PY1'
import io, glob
old = 'COURSE=/storage/emulated/0/DCIM/max_bot_course'
new = 'COURSE="$(cd "$(dirname "$0")" && pwd)"'
n = 0
for f in sorted(glob.glob("eof*.sh")):
    src = io.open(f, encoding="utf-8").read()
    if old in src:
        io.open(f, "w", encoding="utf-8").write(src.replace(old, new))
        n += 1
print("eof-скриптов стало переносимыми:", n)
for f in sorted(glob.glob("eof*.sh")):
    src = io.open(f, encoding="utf-8").read()
    new2 = src.replace("/storage/emulated/0/DCIM/max_bot_course/", '"$COURSE"/')
    if new2 != src:
        io.open(f, "w", encoding="utf-8").write(new2)
        print("  %s: путь вынесен" % f)
for f in sorted(glob.glob("lessons/*.md")) + ["README.txt"]:
    src = io.open(f, encoding="utf-8").read()
    new2 = src.replace("/storage/emulated/0/DCIM/max_bot_course/", "")
    if new2 != src:
        io.open(f, "w", encoding="utf-8").write(new2)
        print("  %s: путь вынесен" % f)
PY1

# --- 1b) eof13.sh: переносимая версия целиком (маркеры уникальны) ---
cat > eof13.sh << 'E13PORT'
#!/bin/sh
# eof13.sh -- урок 13: публичная ссылка через туннель (переносимая версия)
set -e
COURSE="$(cd "$(dirname "$0")" && pwd)"
export COURSE

if ls "$COURSE"/lessons/13_* 2>/dev/null | grep -q .; then
    echo "!! урок 13 уже занят"
    exit 1
fi
cat > "$COURSE"/lessons/13_mybot_public.md << 'MD'
# Урок 13. Публичная ссылка: тест для реальных людей

## Проблема 127.0.0.1

Ссылка вида http://127.0.0.1:8902 открывается только на том телефоне,
где живёт сервер. Работнику с его собственного телефона она бесполезна:
127.0.0.1 -- это "сам себя", а сервер не у него.

## Туннель

tunnel.sh поднимает внешний адрес и пишет его в tunnel.url (в корне
курса). Адрес временный: туннель закрыт -- ссылка умерла. Это режим:
ссылка выдаётся на время тестирования.

## Патч

cmd_test читает tunnel.url при каждой команде "тест": если адрес есть,
ссылка собирается на его основе; если туннель закрыт -- отдаётся
привычный 127.0.0.1. Страницу теста защищает токен сессии, а не
секретность адреса; tunnel.url публикуем только внутри ссылки от бота
(стальное правило №3).

## Практика

1. sh tunnel.sh -- затем cat tunnel.url: там внешний https-адрес;
2. перезапусти main.py и отправь "тест" -- в сообщении будет ссылка
   с адресом туннеля, а не 127.0.0.1;
3. открой её с другого устройства -- страница теста должна открыться;
4. sh untunnel.sh -- и "тест" снова отдаёт локальную ссылку.

## EOF урока: скрипт eof13.sh

    sh eof13.sh
MD
echo "== урок 13 создан"

cd ~/mybot
[ -f main.py ] && cp main.py main.py.bak6
python - <<'PE13'
import io, os
COURSE = os.environ["COURSE"]
src = io.open("main.py", encoding="utf-8").read()
if "tunnel.url" in src:
    print("main.py: правка уже стоит")
else:
    old = ('    send(chat_id, "Ссылка на тест (живёт 24 часа):\\n"\n'
           '        "http://127.0.0.1:8902/t?token=" + token)')
    assert old in src, (
        "строка ссылки в main.py не найдена -- напиши автору курса: "
        "L3espalov@yandex.ru")
    new = ('    base = ""\n'
           '    try:\n'
           '        with open(os.path.join(COURSE, "tunnel.url"),\n'
           '                  encoding="utf-8") as f:\n'
           '            base = f.read().strip().rstrip("/")\n'
           '    except OSError:\n'
           '        pass\n'
           '    link = (base if base else "http://127.0.0.1:8902") \\\n'
           '        + "/t?token=" + token\n'
           '    send(chat_id, "Ссылка на тест (живёт 24 часа):\\n" + link)')
    io.open("main.py", "w", encoding="utf-8").write(src.replace(old, new))
    print("main.py: ссылка собирается из tunnel.url")
PE13
python -m py_compile main.py && echo "eof13: main.py OK"

cd "$COURSE"
sh manifest.sh
echo "== ЗАЛИТО: урок 13. Перезапусти main.py"
E13PORT
echo "== eof13.sh: переносимая версия"

# --- 2) manifest.sh: исключения сборщиков ---
python - <<'PY2'
import io
src = io.open("manifest.sh", encoding="utf-8").read()
old = '"fix_leak.sh", "prepare_sale.sh", "patch_content.sh"}'
if old in src:
    new = ('"fix_leak.sh", "prepare_sale.sh", "patch_content.sh",\n'
           '                 "fix16.sh", "fix_train_exam.sh", "make_sale.sh",\n'
           '                 "fix_pkg_check.sh", "make_buyer.sh"}')
    io.open("manifest.sh", "w", encoding="utf-8").write(src.replace(old, new))
    print("manifest.sh: исключения расширены")
else:
    print("manifest.sh: исключения уже расширены")
PY2
git rm -q -f make_sale.sh 2>/dev/null || rm -f make_sale.sh

# --- 3) START_HERE.txt -- с чего начать покупателю ---
cat > START_HERE.txt << 'SH'
СТАРТ ЗДЕСЬ
Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования
Автор: Беспалов Сергей Сергеевич (l3espalov)

1. Установи Termux (Android) или Python 3 на ПК.
2. Распакуй архив в удобную папку курса.
3. sh install.sh -- установка окружения (Termux).
4. Открой README.txt, затем lessons/00_intro.md.
5. Уроки выполняй по порядку. eof-скрипты запускай из КОРНЯ курса:
   sh eof1.sh -- и так далее, урок подскажет какой.
6. Токен бота MAX создаёшь сам (урок 01) -- в архиве его нет и не
   должно быть.
7. Проверка целостности файлов: sha256sum -c MANIFEST_CHECK.txt.
Лицензия: LICENSE_SALE.txt (коммерческая редакция 2.0).
SH
echo "== START_HERE.txt создан"

# --- 4) манифест корня + коммит ---
sh manifest.sh
git add -A
git commit -q -m "make_buyer.sh: переносимый пакет для покупателя (динамический COURSE, START_HERE). 21.12.2026"
git push || echo "== push не прошёл, сохранено локально"

# --- 5) сборка: git archive -> чистка -> манифест пакета -> zip ---
WORK=$(mktemp -d)
git archive HEAD | tar -x -C "$WORK"
cd "$WORK"
rm -f fix_order.sh fix_manifest.sh fix_fonts_eofs.sh fix_leak.sh \
      prepare_sale.sh patch_content.sh fix16.sh fix_train_exam.sh \
      make_sale.sh make_buyer.sh mybot_code.txt \
      tunnel.url tunnel.pid tunnel.log
rm -rf data __pycache__

# манифест внутри пакета -- под его реальный состав
sh manifest.sh
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 \
    && echo "== манифест пакета сходится" \
    || echo "!! манифест пакета не сходится"

OUT=/storage/emulated/0/Download/botovod_course_v1.zip
rm -f "$OUT"
zip -qr "$OUT" .
echo "== пакет собран: $OUT"

python - <<'PY3'
import zipfile
z = zipfile.ZipFile("/storage/emulated/0/Download/botovod_course_v1.zip")
names = [n for n in z.namelist() if not n.endswith("/")]
bad = [n for n in names if any(x in n.lower() for x in
       ("tunnel.url", "bot_secrets", "mybot_code", ".git/", "data/", "__pycache__"))]
print("файлов в пакете:", len(names))
print("секреты/мусор:", "ЧИСТО" if not bad else "НАЙДЕНЫ: %s" % bad)
print("уроков .md:", len([n for n in names
                          if n.startswith("lessons/") and n.endswith(".md")]))
print("eof-скриптов:", len([n for n in names
                            if n.startswith("eof") and n.endswith(".sh")]))
print("START_HERE:", "START_HERE.txt" in names)
PY3
sh codeshot.sh "пакет-для-покупателя"
echo "== ГОТОВО: передавай покупателю файл Download/botovod_course_v1.zip"
