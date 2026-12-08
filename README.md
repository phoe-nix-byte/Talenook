# 📚 Booknest

**Your reading journey, at your own pace. No pressure. Just stories.**

Booknest is a personal book-tracking application designed to help readers organize their bookshelves, keep track of their reading progress, discover new books, and explore their reading habits. This repository contains a Streamlit app and a Flutter client with the same core features.

Rather than focusing on reading goals or productivity, Booknest provides a comfortable space for readers to enjoy their own reading journeys.

## ✨ Features

### 📖 Personal Bookshelf
- Search for books by title or author.
- Add books to your personal bookshelf.
- Organize books by reading status:
  - Want to Read
  - Currently Reading
  - Read
- Track reading progress by page number.
- Rate books and add personal notes.
- Update or remove books from your collection.

### 🔍 Book Discovery
- Search for books using the Open Library API.
- Browse book information, including titles, authors, publication years, and cover images.
- Discover books to add to your personal collection.

### 📊 Reading Insights
- View reading statistics and activity.
- Explore completed books and pages read.
- Discover favorite authors and genres.
- Visualize reading patterns through interactive charts.

### 📅 Reading Activity
- View daily reading activity through a GitHub-style contribution calendar.
- Track reading history over time.
- See reading patterns without the pressure of daily goals or streaks.

### 💡 Personalized Recommendations
- Discover books based on reading history and personal ratings.
- Explore recommendations based on favorite authors, genres, and subjects.
- Receive personalized suggestions with explanations.

## 🛠️ Tech Stack

| Technology | Purpose |
|---|---|
| Python / Streamlit | Original interactive web application |
| Dart / Flutter | Cross-platform client |
| SQLite | Local storage for Streamlit |
| Supabase | Account-based bookshelf and reading-log storage for Flutter |
| Open Library API | Book search and metadata retrieval |

## 📁 Project Structure

```text
Booknest/
├── streamlit_app/   # Python / Streamlit application
└── flutter_app/     # Flutter client; setup instructions in its README
```

## 🚀 Getting Started

### 1. Clone the repository

```bash
git clone <YOUR_REPOSITORY_URL>
cd Booknest
```

### 2. Create and activate a virtual environment

```bash
python -m venv .venv
```

macOS / Linux:

```bash
source .venv/bin/activate
```

Windows:

```bash
.venv\Scripts\activate
```

### 3. Install Streamlit dependencies

```bash
cd streamlit_app
pip install -r requirements.txt
```

### 4. Run the application

```bash
streamlit run app.py
```

The application will open in your browser.

To run the Flutter client, follow [flutter_app/README.md](flutter_app/README.md).

## 📚 Data Source

Booknest uses the [Open Library API](https://openlibrary.org/developers/api) to retrieve book information and cover images.

The Streamlit app stores bookshelf data locally in SQLite. The Flutter client
stores each signed-in user's shelf and reading activity in Supabase; see its
README for setup and the existing SQLite database is not imported automatically.

## 🌱 Future Development

Booknest is an ongoing project. Planned improvements include:

- Reading statistics dashboard.
- Reading activity calendar.
- Personalized book recommendations.
- Expanded book metadata and discovery.
- Data import and export.

## 💭 Our Philosophy

Reading should be enjoyable, personal, and free from pressure.

Booknest isn't here to tell you how many books to read or how quickly to finish them. It's here to help you keep track of the stories you've enjoyed, discover the ones waiting for you, and understand your own reading habits.

**Your reading journey, at your own pace. No pressure. Just stories.**