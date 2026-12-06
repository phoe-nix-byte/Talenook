"""Numbers for the dashboard."""

from collections import Counter
from datetime import date, timedelta


def _to_date(value):
    if not value:
        return None
    try:
        return date.fromisoformat(str(value)[:10])
    except ValueError:
        return None


def compute_stats(books, pages_by_day):
    read = [b for b in books if b["status"] == "Read"]
    reading = [b for b in books if b["status"] == "Reading"]

    pages = sum(b["pages"] or 0 for b in read)
    pages += sum(min(b["pages_read"] or 0, b["pages"] or 0) for b in reading)

    ratings = [float(b["rating"]) for b in read if b["rating"]]
    avg_rating = sum(ratings) / len(ratings) if ratings else 0

    rating_counts = Counter(min(5, max(1, int(r + 0.5))) for r in ratings)
    rating_rows = [(f"{n} ★", rating_counts.get(n, 0)) for n in range(5, 0, -1)]

    # books finished per month, last 12 months
    tally = Counter()
    for b in read:
        d = _to_date(b["finished_on"])
        if d:
            tally[(d.year, d.month)] += 1

    today = date.today()
    monthly = []
    for back in range(11, -1, -1):
        y, m = divmod(today.year * 12 + (today.month - 1) - back, 12)
        monthly.append((date(y, m + 1, 1).strftime("%b"), tally.get((y, m + 1), 0)))

    authors = Counter(
        b["author"].split(",")[0].strip() for b in read if b["author"]
    ).most_common(5)

    # pages per day from the reading log
    daily = {}
    for key, value in pages_by_day.items():
        d = _to_date(key)
        if d:
            daily[d] = value

    # streak: consecutive days with reading, ending today (or yesterday)
    streak = 0
    day = today if daily.get(today) else today - timedelta(days=1)
    while daily.get(day, 0) > 0:
        streak += 1
        day -= timedelta(days=1)

    last_30 = sum(v for d, v in daily.items() if 0 <= (today - d).days < 30)

    return {
        "books_read": len(read),
        "reading": len(reading),
        "pages": pages,
        "avg_rating": avg_rating,
        "rating_rows": rating_rows,
        "monthly": monthly,
        "authors": authors,
        "daily": daily,
        "streak": streak,
        "pages_per_day": round(last_30 / 30),
    }