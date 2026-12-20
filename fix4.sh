#!/data/data/com.termux/files/usr/bin/sh
# fix4.sh -- проверка, манифест, git, архив (файлы уже скопированы)
cd "$(dirname "$0")"

python3 - <<'PYC'
import os, re, hashlib, datetime, glob, py_compile
py_compile.compile('courseweb.py', doraise=True)
src = open('courseweb.py', encoding='utf-8').read()
for probe in ['foot', 'Беспалов', 'Ботовод', '127968', 'INTRO', '9745']:
    assert probe in src, 'нет в courseweb.py: ' + probe
css = 'static/style.css'
st = open(css, encoding='utf-8').read()
if '.foot{' not in st:
    st += ("\n.foot{margin-top:40px;padding:14px 0 4px;"
           "border-top:1px solid var(--line);color:var(--dim);"
           "font-size:12px;text-align:center}\n"
           ".foot a{color:var(--acc2);text-decoration:none}\n")
    open(css, 'w', encoding='utf-8').write(st)
    print('== стиль подвала добавлен')
else:
    print('== стиль подвала уже есть')
if os.path.isfile('README.txt'):
    rd = open('README.txt', encoding='utf-8').read()
    rd = re.sub(r'\n-{20,}\n© 2026[^\n]*\n(Лицензия:[^\n]*\n)?', '\n', rd)
    if not rd.endswith('\n'): rd += '\n'
    rd += ('-' * 63 + '\n'
        '© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n'
        'Лицензия: LICENSE.txt · Целостность: MANIFEST.txt · '
        'Паспорт: PASSPORT_COURSE.pdf\n')
    open('README.txt', 'w', encoding='utf-8').write(rd)
    print('== README выровнен')
L = sorted(glob.glob('lessons/*.md'))
print('== уроков:', len(L))
assert len(L) == 9, 'в папке lessons должно быть 9 файлов, а есть %d' % len(L)
now = datetime.datetime.now().strftime('%d.%m.%Y %H:%M')
head = ['МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА',
    'Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования',
    'Автор: Беспалов Сергей Сергеевич (l3espalov)',
    'Дата расчёта: ' + now, 'Алгоритм: SHA-256', '',
    'Хэш                              файл', '-' * 79]
ck = []
for root, dirs, files in os.walk('.'):
    dirs[:] = [d for d in dirs if d not in
        ('__pycache__', '.thumbnails', 'node_modules', '.git')]
    for fn in sorted(files):
        fp = os.path.join(root, fn)
        if fp.startswith('./'): fp = fp[2:]
        if fn in ('MANIFEST.txt', 'MANIFEST_CHECK.txt') or \
           fn.endswith(('.pid', '.log')):
            continue
        try: h = hashlib.sha256(open(fp, 'rb').read()).hexdigest()
        except Exception: continue
        head.append('%s  %s' % (h, fp)); ck.append('%s  %s' % (h, fp))
head += ['', 'Проверка: sha256sum -c MANIFEST_CHECK.txt',
    '© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.']
open('MANIFEST.txt', 'w', encoding='utf-8').write('\n'.join(head) + '\n')
open('MANIFEST_CHECK.txt', 'w', encoding='utf-8').write('\n'.join(ck) + '\n')
print('== манифест:', len(ck), 'файлов -- OK')
PYC

sh stop.sh && sh start.sh

if [ ! -d .git ]; then git init -q; echo "== git init: сделан"; fi
cat > .gitignore <<'GITE'
state.json
bot_state.json
chat_sessions.json
course_sessions.json
*.pid
*.log
__pycache__/
.thumbnails/
GITE
git add -A
if git -c user.name="l3espalov" -c user.email="L3espalov@yandex.ru" \
    commit -q -m "Курс «Ботовод»: создаём ботов с помощью ИИ без навыков программирования. Первая фиксация 20.12.2026"; then
    echo "== коммит: сделан"
else
    echo "== коммит: нечего коммитить или уже есть"
fi
git log --oneline -3 2>/dev/null || true

command -v zip >/dev/null 2>&1 || pkg install -y zip
STAMP=$(date +%Y%m%d_%H%M)
OUT="/storage/emulated/0/Download/max_bot_course_copyright_${STAMP}.zip"
zip -r -q "$OUT" . \
    -x "state.json" "bot_state.json" "chat_sessions.json" \
       "course.log" "*.pid" "__pycache__/*" ".thumbnails/*" \
       "max_bot_course_*" "course_full_*" ".git/*" "fix*.sh" \
       "install_course.sh"
echo "== архив: $OUT"
echo "== файлов: $(unzip -l "$OUT" | tail -1 | awk '{print $2}')"
echo "== ГОТОВО. Push на GitHub:"
echo "   git remote add origin https://github.com/l3espalov/botovod.git"
echo "   git push -u origin main"
