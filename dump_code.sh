#!/data/data/com.termux/files/usr/bin/sh
# dump_code.sh -- слить весь код курса в один txt
cd "$(dirname "$0")"
OUT="/storage/emulated/0/Download/course_full_$(date +%Y%m%d_%H%M).txt"
: > "$OUT"
for f in courseweb.py *.sh lessons/*.md; do
    [ -f "$f" ] || continue
    printf '===== ФАЙЛ: %s (%s строк) =====\n' "$f" "$(wc -l < "$f")" >> "$OUT"
    cat "$f" >> "$OUT"
    printf '\n\n' >> "$OUT"
done
echo "== готово: $OUT"
wc -l "$OUT"
du -h "$OUT"
