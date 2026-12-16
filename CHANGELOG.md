# Changelog

## v7.0 (in progress)
- Main page: "Reading progress" card with a one-line page update for books on Reading
- For you page: Hardcover genres and moods in the embeddings
- English only for the first release (US and Canada); Korean is hidden behind AppSettings.koreanEnabled
- "Get this book" card: Amazon, Kindle, Barnes & Noble and Bookshop.org (US) or Indigo (Canada); only for Want to read and books not on a shelf
- Locations enabled: Google Maps with bookstores near you (Places API through the nearby-bookstores Edge Function); Directions opens Apple Maps on iPhone, "Check stock" for chains
- Community enabled: Readers' notes and Share your thoughts (spoilers blurred, report or hide)
- Settings: "Show tab names" switch; shorter tab names (Bookshelf, Search, For you, Nearby, Profile)

## v6.1 
- Native Google sign-in on iPhone; bundle ID is now io.talenook.app
- Cleaner splash: plain cream launch screen
- "Currently reading" card with page progress
- For you: fresh picks on every launch
- For you ML: Supabase gte-small embeddings, taste vector, Ridge rating model, author and genre scores
- For you unlocks after 8 ratings, with a "Rate more books" progress card
- Search bars: ✕ to clear and → to search, keyboard closes
- README: How to run and the ML process

## v6.0
- Flutter rewrite and the rename to Talenook
- Supabase login (email and Google), tabs, search, book page, notes, settings, Korean, dark mode, app icon

## v5.0
- Google Books search with Open Library fallback
- Book page with descriptions, "Not for me" shelf, half-star ratings, Korean
- ML For you: sentence-transformer embeddings and a personal rating model

## v4.2
- Logo, favicon and CI 

## v4.1
- Splash screen with a random author quote on open
- App name and tagline in config.py

## v4.0
- Dashboard tab: stat cards, GitHub-style heatmap, books per month, ratings, top authors
- reading_log table so progress updates feed the heatmap, streak and pages per day

## v3.0
- "For you" tab: recommendations ranked with TF-IDF and cosine similarity on Open Library subjects

## v2.0
- Goodreads-style home: currently reading cards, stacked-cover shelf rows, shelf search
- Smaller buttons

## v1.2
- Dark mode toggle (sun/moon icon), dark.css, organized styles.css

## v1.1
- Live search dropdown with book preview

## v1.0
- Shelves, SQLite storage, Open Library search, progress, ratings and notes