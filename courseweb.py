#!/usr/bin/env python3
# courseweb.py -- веб-интерфейс курса (localhost:8910)
# v4: домик в шапке, интро-блок, склейка абзацев, таблицы,
#     чек-боксы (в том числе внутри списков), последний урок
#     без "Далее", подвал с копирайтом, название "l3otschool".
import http.server, os, re

DIR = os.path.dirname(os.path.abspath(__file__))
LESS = os.path.join(DIR, "lessons")
HOST, PORT = "127.0.0.1", 8910

INTRO = (
    "<div class='intro'>"
    "<h2>Что это за курс</h2>"
    "<p>Это <b>ознакомительный курс</b>: он показывает, как из простой "
    "идеи рождается работающий бот -- от первого вопроса в чате до "
    "живого веб-интерфейса, доступного с двух устройств через туннель.</p>"
    "<p>Написание настоящего бота зависит только от <b>фантазии "
    "исполнителя</b>: те же шаги превращаются в бота-экзаменатора, "
    "бота-конспект или бота-напоминалку. Курс не привязан к одной теме "
    "и не учит «одному правильному решению» -- он учит строить каркас, "
    "в который встанет любая идея.</p>"
    "<p><b>Навыки программирования не обязательны.</b> Каждый шаг "
    "расписан командой за командой: код можно просто копировать, "
    "вставлять в терминал и запускать. Понимание придёт по ходу -- "
    "так это работает у всех, кто впервые открывает терминал.</p>"
    "<p class='dim'>Читай уроки по порядку и отмечай пройденные -- "
    "прогресс хранится в браузере.</p>"
    "</div>")


def _esc(s):
    return (str(s or "").replace("&", "&amp;")
            .replace("<", "&lt;").replace(">", "&gt;"))


def _a(s):
    return _esc(s).replace('"', "&quot;")


def lessons_list():
    out = []
    for f in sorted(os.listdir(LESS)):
        if not f.endswith(".md"):
            continue
        t = f[:-3]
        try:
            with open(os.path.join(LESS, f), encoding="utf-8") as fh:
                for ln in fh:
                    if ln.strip().startswith("#"):
                        t = ln.strip().lstrip("# ").strip()
                        break
        except Exception:
            pass
        out.append((f, t))
    return out


def _inline(s):
    s = _esc(s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", s)
    s = re.sub(r"`([^`]+?)`", r"<code class='ic'>\1</code>", s)
    return s


_STOP = re.compile(r"^(#{1,4}\s|- |\d+\.\s|> |```|!\[|\[|\|)")


def md2html(md, key=""):
    out, code = [], False
    lines = md.split("\n")
    i = 0
    while i < len(lines):
        st = lines[i].strip()
        if st.startswith("```"):
            out.append("</code></pre></div>" if code else
                "<div class='cb'><button class='cp' onclick='cp(this)'>"
                "копировать</button><pre><code>")
            code = not code
            i += 1
            continue
        if code:
            out.append(_esc(lines[i]))
            i += 1
            continue
        if not st:
            i += 1
            continue
        m = re.match(r"^(#{1,4})\s+(.*)$", st)
        if m:
            n = len(m.group(1)) + 1
            out.append("<h%d>%s</h%d>" % (n, _inline(m.group(2)), n))
            i += 1
            continue
        if st.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                cells = [c.strip() for c in
                         lines[i].strip().strip("|").split("|")]
                if not all(re.match(r"^:?-{2,}:?$", c) for c in cells):
                    rows.append(cells)
                i += 1
            if rows:
                t = ["<table>"]
                for ri, r in enumerate(rows):
                    tg = "th" if ri == 0 else "td"
                    t.append("<tr>" + "".join(
                        "<%s>%s</%s>" % (tg, _inline(c), tg)
                        for c in r) + "</tr>")
                t.append("</table>")
                out.append("".join(t))
            continue
        if st.startswith("- ") or re.match(r"^\d+\.\s", st):
            txt = (st[2:] if st.startswith("- ")
                   else re.sub(r"^\d+\.\s", "", st))
            parts = [txt]
            i += 1
            while i < len(lines):
                nxt = lines[i].strip()
                if not nxt or _STOP.match(nxt):
                    break
                parts.append(nxt)
                i += 1
            full = " ".join(parts)
            mcb = re.match(r"^\[([ xX])\]\s*(.*)$", full)
            if mcb:
                out.append("<li>%s</li>" % cbx(mcb.group(2), key))
            else:
                out.append("<li>%s</li>" % _inline(full))
            continue
        if st.startswith("> "):
            out.append("<blockquote>%s</blockquote>" % _inline(st[2:]))
            i += 1
            continue
        m = re.match(r"^!\[(.*?)\]\((.+?)\)$", st)
        if m:
            out.append("<img class='li' alt='%s' src='/static/%s'>"
                       % (_a(m.group(1)), _a(m.group(2))))
            i += 1
            continue
        m = re.match(r"^\[([ xX])\]\s*(.*)$", st)
        if m:
            out.append("<p class='chk'>%s</p>" % cbx(m.group(2), key))
            i += 1
            continue
        parts = [st]
        i += 1
        while i < len(lines):
            nxt = lines[i].strip()
            if not nxt or _STOP.match(nxt):
                break
            parts.append(nxt)
            i += 1
        out.append("<p>%s</p>" % _inline(" ".join(parts)))
    if code:
        out.append("</code></pre></div>")
    return "\n".join(out)


def cbx(text, key):
    import hashlib as _h
    h = _h.md5((key + "|" + text).encode("utf-8")).hexdigest()[:8]
    k = "chk_" + _a(key) + "_" + h
    return ("<label class='cbx'><input type='checkbox' data-chk='%s' "
            "style='accent-color:#3ec6f0'>%s</label>" % (k, _inline(text)))


CHK_JS = ("<script>(function(){"
    "var cs=document.querySelectorAll(\"input[data-chk]\");"
    "for(var i=0;i<cs.length;i++){(function(c){"
    "var k=\"l3ochk_\"+location.pathname+\"_\"+c.getAttribute(\"data-chk\");"
    "try{if(localStorage.getItem(k)==\"1\")c.checked=true;}catch(e){}"
    "c.addEventListener(\"change\",function(){try{"
    "localStorage.setItem(k,c.checked?\"1\":\"0\");}catch(e){}});"
    "})(cs[i]);}})();</script>")


def page(title, body):
    import time as _t
    v = str(int(_t.time()))
    home = ("<svg class='hico' viewBox='0 0 24 24' aria-hidden='true'>"
        "<path d='M3 11.5 L12 4 L21 11.5'/>"
        "<path d='M6 10.5 V20 H18 V10.5'/>"
        "<path d='M10 20 V14.5 H14 V20'/></svg>")
    return ("<!doctype html><html lang='ru'><head><meta charset='utf-8'>"
        "<meta name='viewport' content='width=device-width, initial-scale=1'>"
        "<meta name='theme-color' content='#050510'><title>" + _esc(title)
        + "</title><link rel='stylesheet' href='/static/style.css'>"
        "<link rel='stylesheet' href='/static/css/design.css?v=" + v + "'>"
        "</head><body><canvas id='starfield' aria-hidden='true'></canvas>"
        "<header class='c-head'>"
        "<a class='c-logo' href='http://134.0.115.235/' title='l3otschool -- на сайт'>"
        "<canvas class='lgo' width='48' height='48' aria-hidden='true'></canvas>"
        "<span class='ltxt'>l3o<em>tschool</em></span></a>"
        "<b class='c-title'>" + _esc(title) + "</b>"
        "<a class='c-btn' href='/'>" + home
        + "<span class='cbtn-tx'>На главную</span></a></header>"
        "<main>" + body + "</main>"
        "<script src='/static/js/starfield.js?v=" + v + "' defer></script>"
        "<script src='/static/js/main.js?v=" + v + "' defer></script>"
        "<script src='/static/app.js'></script>"
        "<footer class='foot'>© 2026 l3otschool "
        "· условия использования -- в файле LICENSE.txt</footer>"
        + CHK_JS + "</body></html>")

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_GET(self):
        try:
            self.route()
        except BrokenPipeError:
            pass

    def route(self):
        p = self.path.split("?")[0]
        if p == "/":
            cards = ""
            ls = lessons_list()
            for f, t in ls:
                cards += ("<a class='card' href='/lesson/%s'>"
                    "<span class='ttl'>%s</span>"
                    "<span class='st' data-lid='%s'></span></a>"
                    % (_a(f), _esc(t), _a(f)))
            body = ("<p class='kicker'>// курс: навык будущего — в вашем телефоне</p>"
                "<h1>l3otschool: создаём ботов с помощью ИИ "
                "без навыков программирования</h1>"
                "<p class='hero-sub'><span id='typewriter' aria-live='polite'></span>"
                "<span class='caret' aria-hidden='true'></span></p>"
                + INTRO +
                "<p class='dim'>Уроков: %d. Прогресс хранится "
                "в браузере.</p><div class='pb'>"
                "<div class='pbf' id='pbf'></div></div>"
                "<p class='dim' id='ptx'></p><div class='mlist'>"
                % len(ls) + cards + "</div>")
            self._page("Курс", body)
        elif p.startswith("/lesson/"):
            fn = p[len("/lesson/"):].replace("/", "")
            fp = os.path.join(LESS, fn)
            if not os.path.isfile(fp) or not fn.endswith(".md"):
                return self._page("404",
                    "<p class='dim'>Урок не найден.</p>")
            md = open(fp, encoding="utf-8").read()
            title = fn[:-3]
            for ln in md.split("\n"):
                if ln.strip().startswith("#"):
                    title = ln.strip().lstrip("# ").strip()
                    break
            body = md2html(md, fn)
            body += ("<div class='donebox'><button class='db' "
                "data-lid='%s' onclick='toggleDone(this)'>"
                "&#10003; Урок пройден</button></div>" % _a(fn))
            fls = [f for f, _ in lessons_list()]
            i = fls.index(fn) if fn in fls else -1
            if i >= 0:
                pf = fls[i - 1] if i > 0 else None
                nf = fls[i + 1] if i + 1 < len(fls) else None
                pl = ("<a class='ln' href='/lesson/%s'>&#8592; "
                      "Назад</a>" % _a(pf)) if pf else \
                     "<span class='ln dis'>&#8592;</span>"
                if nf:
                    nl = ("<a class='ln' href='/lesson/%s'>"
                          "Далее &#8594;</a>" % _a(nf))
                    nav = ("<nav class='lnav'>%s<span class='lcnt'>"
                           "%d / %d</span>%s</nav>"
                           % (pl, i + 1, len(fls), nl))
                else:
                    nav = ("<nav class='lnav'>%s<span class='lcnt'>"
                           "%d / %d · это последний урок курса"
                           "</span></nav>"
                           % (pl, i + 1, len(fls)))
                body += nav
            self._page(title, body)
        elif p.startswith("/static/"):
            fp = os.path.join(DIR, p.lstrip("/"))
            if not os.path.isfile(fp):
                return self._404()
            b = open(fp, "rb").read()
            ct = "application/octet-stream"
            if p.endswith(".css"):
                ct = "text/css"
            elif p.endswith(".js"):
                ct = "application/javascript"
            elif p.endswith(".png"):
                ct = "image/png"
            elif p.endswith(".jpg") or p.endswith(".jpeg"):
                ct = "image/jpeg"
            elif p.endswith(".svg"):
                ct = "image/svg+xml"
            extra = "; charset=utf-8" if ct.startswith("text/") else ""
            self.send_response(200)
            self.send_header("Content-Type", ct + extra)
            self.end_headers()
            self.wfile.write(b)
        else:
            self._page("404", "<p class='dim'>Страница не найдена.</p>")

    def _page(self, title, body):
        b = page(title, body).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def _404(self):
        self._page("404", "<p class='dim'>404</p>")


def run():
    srv = http.server.ThreadingHTTPServer((HOST, PORT), H)
    print("Курс: http://%s:%d  (Ctrl+C -- стоп)" % (HOST, PORT))
    srv.serve_forever()


if __name__ == "__main__":
    run()
