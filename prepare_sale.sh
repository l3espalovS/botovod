#!/bin/sh
# prepare_sale.sh -- коммерческая лицензия 2.0 + MANIFEST + снимок
set -e
cd "$(dirname "$0")"

cat > LICENSE_SALE.txt << 'LIC'
ЛИЦЕНЗИЯ НА КУРС "Ботовод: создаём ботов с помощью ИИ
без навыков программирования" -- КОММЕРЧЕСКАЯ РЕДАКЦИЯ 2.0

Правообладатель: Беспалов Сергей Сергеевич (l3espalov)
Город: Новоалтайск
Контакт: L3espalov@yandex.ru

1. ПРЕДМЕТ
   Правообладатель продаёт Покупателю курс (архив с уроками,
   веб-интерфейсом и скриптами) на условиях настоящей лицензии.

2. ПРАВА ПОКУПАТЕЛЯ
   - использовать Курс для собственного обучения на своих устройствах;
   - запускать код Курса, копировать и править его для личных целей.

3. ЗАПРЕЩЕНО ПОКУПАТЕЛЮ
   - перепродавать Курс целиком или частично;
   - выкладывать Курс или его части в открытый доступ;
   - выдавать Курс за собственное произведение (удалять указания автора).

4. АВТОРСКОЕ ПРАВО
   Авторское право принадлежит Правообладателю (ст. 1257 ГК РФ).
   Целостность файлов -- MANIFEST.txt (SHA-256),
   паспорт авторства -- PASSPORT_COURSE.pdf.

5. РЕДАКЦИИ
   Редакции до 2.0 распространялись бесплатно (см. LICENSE.txt 1.1).
   Настоящая редакция 2.0 применяется к коммерческим поставкам
   с даты первой продажи. На бесплатное распространение Правообладателем
   продолжают действовать условия LICENSE.txt 1.1.

Версия: 2.0 от 21.12.2026
LIC
echo "== LICENSE_SALE.txt создан"

python - <<'EOF'
import hashlib, io, os, time
EXCLUDE = {"MANIFEST.txt", "MANIFEST_CHECK.txt", "codeshot.sh",
           "fix_order.sh", "fix_manifest.sh", "fix_fonts_eofs.sh",
           "prepare_sale.sh"}
rows = []
for root, dirs, files in os.walk("."):
    if ".git" in root.split(os.sep):
        continue
    for f in files:
        if f in EXCLUDE:
            continue
        rel = os.path.relpath(os.path.join(root, f), ".").replace(os.sep, "/")
        rows.append((hashlib.sha256(open(rel, "rb").read()).hexdigest(), rel))
rows.sort(key=lambda x: x[1])
body = "\n".join("%s  %s" % (h, r) for h, r in rows)
io.open("MANIFEST_CHECK.txt", "w", encoding="utf-8").write(body + "\n")
head = ("МАНИФЕСТ ЦЕЛОСТНОСТИ КУРСА\n"
        "Курс: Ботовод: создаём ботов с помощью ИИ без навыков программирования\n"
        "Автор: Беспалов Сергей Сергеевич (l3espalov)\n"
        "Дата расчёта: %s\nАлгоритм: SHA-256\n\n" % time.strftime("%d.%m.%Y %H:%M"))
io.open("MANIFEST.txt", "w", encoding="utf-8").write(
    head + "-" * 79 + "\n" + body + "\n\nПроверка: sha256sum -c MANIFEST_CHECK.txt\n"
    "В проверке не участвуют MANIFEST.txt, MANIFEST_CHECK.txt и служебные скрипты.\n"
    "© 2026 Беспалов Сергей Сергеевич (l3espalov). Все права защищены.\n")
print("== MANIFEST пересчитан:", len(rows), "файлов")
EOF
sha256sum -c MANIFEST_CHECK.txt > /dev/null 2>&1 && echo "== MANIFEST сходится" \
    || echo "!! MANIFEST не сходится -- кидай вывод целиком"

git add -A
git commit -q -m "Коммерческая лицензия 2.0 (LICENSE_SALE.txt) к продаже через WB/Ozon. 21.12.2026" || true
git push || echo "== push не прошёл, сохранено локально"
sh codeshot.sh "лицензия-2.0-готова"
echo "== ГОТОВО: пакет готов к сборке продаваемого архива (sh snapshot.sh)"
