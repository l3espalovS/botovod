#!/bin/sh
# eof7b.sh -- пополнение банка вопросов (идемпотентно)
set -e
python - <<'EOF'
import io, json
p = "/data/data/com.termux/files/home/mybot/data/questions.json"
NEW = {"q": "Курсор для /updates в API MAX называется...",
       "options": ["update_id", "marker", "offset"],
       "correct": 1}
b = json.load(io.open(p, encoding="utf-8"))
qs = b.setdefault("questions", [])
if any(q.get("q") == NEW["q"] for q in qs):
    print("вопрос уже в банке -- ничего не делаю")
else:
    qs.append(NEW)
    io.open(p, "w", encoding="utf-8").write(
        json.dumps(b, ensure_ascii=False, indent=2))
    print("вопрос добавлен, всего:", len(qs))
assert all(isinstance(q.get("correct"), int) and q.get("options") for q in qs)
print("банк валиден:", len(qs), "вопросов")
EOF
