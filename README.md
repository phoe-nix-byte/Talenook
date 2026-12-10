# 📚 Booknest

*Your reading journey, at your own pace. No pressure. Just stories.*

Booknest is a personal reading tracker built with [Streamlit](https://streamlit.io).
Find books, put them on your shelves, track your progress, rate what you read,
and see your reading stats, in English or Korean, in light or dark mode.

---

## ✨ Features

### 📚 My Bookshelf
- **Four shelves:** 🔖 Want to read · 📖 Reading · ✅ Read · 🙅 Not for me (취향 아님).
  "Not for me" is a gentle place for books you put down, so nobody feels discouraged.
- **Currently reading** cards with a progress bar and an *Update progress / shelf* shortcut.
- **Search your shelves:** a live dropdown that finds books you've already added and shows
  which shelf each one is on.
- **Add books from any shelf:** every shelf has its own search bar. Pick a book from the
  dropdown and it goes straight onto that shelf.
- **Update / rate / notes** panel on each book: move it between shelves, update pages,
  rate it and write notes.

### 🔎 Search books
- **Live dropdown search:** results appear as you type (2+ letters), each with a small cover,
  title, author and year.
- **Google Books first, Open Library as a fallback.** Results are saved to a local catalog,
  so repeat searches are instant.
- **Book preview** with a description, and buttons to add the book to a shelf.

### 📖 Book page
Click any book on your shelves to open its page:
- A large cover, the title, "by Author", year and page count.
- **Public rating** (stars, average and number of ratings) from Google Books or Open Library.
- **Shelf status button.** Click it to open a pop-up and move the book to another shelf.
- **Your rating:** hover over the stars and click. The left half of a star gives a half star (4.5 ★).
  Click your rating again to clear it.
- **About this book:** the description, fetched once and cached.

### ✨ For you
Recommendations based on the subjects of the books you rated 4★ or higher
(Open Library subjects + TF-IDF similarity).

### 📊 Dashboard
Books and pages read, average rating, current streak, a reading-activity heatmap,
books finished per month, your rating spread, and your most-read authors.

### ⚙ Settings
The gear icon in the top-left opens:
- **Language:** English / 한국어. The whole interface switches to Korean.
- **Dark mode:** a warm dark theme.

---

## 🚀 Getting started

### 1. Install
```bash
pip install -r requirements.txt
```

`requirements.txt`:
```
streamlit
streamlit-keyup
requests
scikit-learn
numpy
pillow
```
Booknest needs a recent Streamlit release that includes **Components v2**
(`st.components.v2`). The live search bars (`streamlit-keyup`) and the hover star
rating rely on it. If something doesn't show up, run `pip install -U streamlit`.

### 2. Add your Google Books API key (recommended)
Without a key, Google Books shares a tiny public quota that's often used up. Booknest
then falls back to Open Library, which works but has fewer covers and descriptions.

1. Go to [Google Cloud Console](https://console.cloud.google.com/), create a project,
   enable **Books API**, and create an **API key** under *APIs & Services → Credentials*.
2. Create `.streamlit/secrets.toml`:
   ```toml
   GOOGLE_BOOKS_API_KEY = "your-key-here"
   ```
3. Keep this file private. It's listed in `.gitignore`, so it never goes to GitHub.

You can also set the key as an environment variable named `GOOGLE_BOOKS_API_KEY`.

### 3. Run
```bash
streamlit run app.py
```

### Optional: pre-fill the catalog
```bash
python3 import_catalog.py
```
This imports popular books from Open Library across about 20 genres, so search feels
instant from the start.

---

## 🗂 Project structure

```
streamlit_app/
├── app.py                  # Main page: header, settings, tabs, shelves, search
├── config.py               # App name and taglines
├── import_catalog.py       # One-time catalog import from Open Library
├── requirements.txt
├── .streamlit/
│   ├── config.toml         # Light theme colors
│   └── secrets.toml        # Your Google Books key (not committed)
├── assets/
│   ├── styles.css          # Main styles
│   ├── dark.css            # Dark mode overrides
│   └── images/             # Logos and icons
├── components/
│   ├── book_card.py        # Shelf card + update / rate / notes panel
│   ├── book_page.py        # Book page with shelf pop-up and rating
│   ├── star_input.py       # Hover-and-click half-star rating
│   ├── search_dropdown.py  # Dropdown list of search results
│   ├── result_card.py      # Search preview
│   ├── rec_card.py         # Recommendation card
│   ├── dashboard.py        # Stats, heatmap and charts
│   ├── common.py           # Cover, stars and rating helpers
│   ├── splash.py           # Welcome screen with a reading quote
│   └── favicon.py
├── services/
│   ├── db.py               # SQLite: catalog, shelf, reading log
│   ├── book_search.py      # Local catalog → Google Books → Open Library
│   ├── google_books.py     # Google Books API
│   ├── book_details.py     # Descriptions (cached)
│   ├── ratings.py          # Public ratings
│   ├── recommend.py        # "For you" recommendations
│   ├── stats.py            # Dashboard numbers
│   └── i18n.py             # Translations (English / Korean)
├── data/bookshelf.db       # Your books (SQLite)
└── tests/test_stats.py
```

---

## 🌏 Adding or changing translations

All interface text goes through `t()` in `services/i18n.py`. The English text is the key:

```python
st.caption(t("No books found. Try another title or author."))
```

To translate something, add it to the `KO` dictionary:

```python
KO = {
    "Not for me": "취향 아님",
    ...
}
```

Text without a translation simply stays in English. Shelf names are stored in English
in the database and only translated on screen, so switching languages never changes
your data.

---

## 🧪 Tests

```bash
python -m pytest tests
```

---

## 📌 Data sources
- [Google Books API](https://developers.google.com/books): search, covers, descriptions, ratings
- [Open Library](https://openlibrary.org/developers/api): fallback search, covers, descriptions,
  ratings and subjects for recommendations
