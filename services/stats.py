"""Numbers for the dashbord"""

from collections import Counter
from datetime import date

def _to_date(value):
    if not value:
        return None

    try:
        return date.fromisoformat(str(value)[:10])
    except ValueError:
        return None

def compute_state(books):
    read = [b for b in books if b["status"] == "Read"]
    reading = [b for b in books if b["status"] == "Reading"]

    pages = sum(b["pages"] or 0 for b in read)
    pages += sum(min(b["pages_read"] or 0, b["pages"] or 0) for b in reading)

    ratings = [float(b["rating"]) for b in read if b["rating"]]
    avg_rating = sum(ratings) / len(ratings) if ratings else 0

    rating_counts = Counter(min(5, max(1, int(r + 0.5))) for r in ratings)
    rating_rows = [(f"{n} ★", rating_counts.get(n, 0)) for n in range(5, 0, -1)]

    # books finished per day (feeds the heatmap)
    by_day = Counter(
        d for d in (_to_date(b["finished_on"]) for b in read) if d
    )

    # books finished per month, last 12 months
    tally = Counter()
    for d, n in by_day.items():
        tally[(d.year, d.month)] += n

    today = date.today()
    monthly = []
    for back in range(11, -1, -1):
        y, m = divmod(today.year * 12 + (today.month - 1) - back, 12)
        monthly.append((date(y, m + 1, 1).strftime("%b"), tally.get((y, m + 1), 0)))

    authors = Counter(
        b["author"].split(",")[0].strip() for b in read if b["author"]
    ).most_common(5)

    return {
        "books_read": len(read),
        "reading": len(reading),
        "pages": pages,
        "avg_rating": avg_rating,
        "rating_rows": rating_rows,
        "by_day": by_day,
        "monthly": monthly,
        "authors": authors,
    }