"""Dashboard tab: stat cards, activity heatmap and charts.
Built from HTML/CSS so it follows the dark-mode toggle."""

import html
from datetime import date, timedelta

import streamlit as st

from services.stats import compute_stats


def _panel(title, body, note=""):
    note_html = f'<div class="panel-note">{note}</div>' if note else ""
    return (
        '<div class="panel">'
        f'<div class="panel-title">{title}</div>'
        f"{body}{note_html}</div>"
    )


def _stat_cards(s):
    avg = f'{s["avg_rating"]:.1f} ★' if s["avg_rating"] else "–"
    items = [
        (s["books_read"], "Books read"),
        (f'{s["pages"]:,}', "Pages read"),
        (avg, "Avg rating"),
        (s["reading"], "Reading now"),
        (s["streak"], "Day streak"),
        (s["pages_per_day"], "Pages / day (30d)"),
    ]
    cards = "".join(
        f'<div class="stat-card"><div class="stat-value">{v}</div>'
        f'<div class="stat-label">{label}</div></div>'
        for v, label in items
    )
    return f'<div class="stat-grid">{cards}</div>'


def _level(pages):
    if pages <= 0:
        return 0
    if pages < 20:
        return 1
    if pages < 50:
        return 2
    if pages < 100:
        return 3
    return 4


def _heatmap(daily):
    today = date.today()
    start = today - timedelta(days=364)
    start -= timedelta(days=(start.weekday() + 1) % 7)   # back up to a Sunday
    total = (today - start).days + 1

    cells = []
    for i in range(total):
        d = start + timedelta(days=i)
        n = daily.get(d, 0)
        tip = f"{n} page{'s' if n != 1 else ''} read on {d:%b} {d.day}, {d.year}"
        cells.append(f'<div class="hm l{_level(n)}" title="{tip}"></div>')

    months, prev = [], None
    for w in range((total + 6) // 7):
        d = start + timedelta(days=7 * w)
        text = d.strftime("%b") if d.month != prev else ""
        if w == 0 and (d + timedelta(days=7)).month != d.month:
            text = ""
        months.append(f"<div>{text}</div>")
        prev = d.month

    legend = (
        '<div class="heat-legend">Less'
        '<div class="hm"></div><div class="hm l1"></div><div class="hm l2"></div>'
        '<div class="hm l3"></div><div class="hm l4"></div>More</div>'
    )
    return (
        '<div class="heat-scroll">'
        f'<div class="heat-months">{"".join(months)}</div>'
        f'<div class="heatmap">{"".join(cells)}</div>'
        "</div>" + legend
    )


def _vbars(rows):
    top = max(v for _, v in rows) or 1
    cols = "".join(
        f'<div class="vbar"><div class="vbar-num">{v or ""}</div>'
        f'<div class="vbar-fill" style="height:{int(v / top * 100)}px"></div>'
        f'<div class="vbar-label">{label}</div></div>'
        for label, v in rows
    )
    return f'<div class="vbars">{cols}</div>'


def _hbars(rows):
    top = max(v for _, v in rows) or 1
    return "".join(
        f'<div class="hbar-row"><div class="hbar-label">{html.escape(label)}</div>'
        f'<div class="hbar-track"><div class="hbar-fill" style="width:{v / top * 100:.0f}%"></div></div>'
        f'<div class="hbar-num">{v}</div></div>'
        for label, v in rows
    )


def dashboard(books, pages_by_day):
    if not books:
        st.info("Add and finish a few books and your reading stats will show up here.")
        return

    s = compute_stats(books, pages_by_day)
    st.markdown(_stat_cards(s), unsafe_allow_html=True)

    today = date.today()
    year_pages = sum(v for d, v in s["daily"].items() if 0 <= (today - d).days < 365)
    note = (
        f"{year_pages:,} pages in the last year"
        if year_pages else "Update your progress on a book and today gets its first square."
    )
    st.markdown(
        _panel("Reading activity", _heatmap(s["daily"]), note),
        unsafe_allow_html=True,
    )

    c1, c2 = st.columns(2)
    with c1:
        st.markdown(
            _panel("Books finished per month", _vbars(s["monthly"])),
            unsafe_allow_html=True,
        )
    with c2:
        st.markdown(
            _panel("My ratings", _hbars(s["rating_rows"])),
            unsafe_allow_html=True,
        )

    authors = (
        _hbars(s["authors"])
        if s["authors"]
        else '<div class="panel-note">Finish a few books to see your top authors.</div>'
    )
    st.markdown(_panel("Most-read authors", authors), unsafe_allow_html=True)