# TALENOOK

A reading app: keep your bookshelf, search books, take notes, and get
book picks made for you.

Built with Flutter + Supabase (login, database, Edge Functions).

## Running it

```
flutter run --dart-define-from-file=supabase.env.json
```

`supabase.env.json` holds the Supabase URL/key, the Google Books key and the
Google sign-in client IDs. It's private: never commit it.

Tests: `flutter test`

---

## Recommendations (ML) — how the For you tab works

### The big idea

The app reads what each book is about, learns what *you* like from your
ratings, and ranks new books by how much it thinks you'll like them.
Every time the app opens you get a fresh mix.

### Step by step

**1. Turn each book into numbers (embeddings)**

- Each book becomes one piece of text: `Title. by Author. Genres. Description`.
- A small AI model, **gte-small**, turns that text into **384 numbers**
  (an "embedding"). Books about similar things get similar numbers: two dark
  psychological thrillers end up close together, a cookbook ends up far away.
- gte-small is built into Supabase Edge Functions (no API key, no cost per
  call). It's the same size as the `all-MiniLM-L6-v2` model the Streamlit
  version uses. It only understands **English**, so Korean books match less well.
- Embeddings are saved in the `book_embeddings` table, together with each
  book's genres, so every book is only processed once.
- "How similar are two books?" = **cosine similarity** = multiply their
  numbers pairwise and add up (from -1 to 1, higher = more alike).

**2. Learn your taste (four signals, all from your ratings)**

| Signal | What it is | Range |
| --- | --- | --- |
| **Predicted stars** | A **Ridge regression** model learns "embedding → your rating" from your rated books | 0.5–5 ★ |
| **Taste vector** | The average of your books' embeddings, weighted by *rating − 3*: 5★ pulls strongly toward a book, 1★ pushes away, 3★ is neutral | similarity −1 to 1 |
| **Author score** | How you rated other books by the same author | −1 (disliked) to +1 (loved) |
| **Genre score** | How you rated books in the same genres (thriller, sci-fi…) | −1 to +1 |

What counts as a rating:
- a star rating (halves allowed) → that rating
- **Not for me** without stars → counts as **1★**
- on Read/Reading but not rated → a small plus (+0.5) for the taste vector,
  author and genre scores, but not used to train Ridge

**Why Ridge regression?** You have tens of ratings but 384 numbers per book
(more features than examples). Ridge is a straight-line model with a penalty
(*alpha*) that keeps every weight small, so it doesn't just memorise your
books. Fancier models (random forests, LightGBM, neural nets) need hundreds
or thousands of examples and would overfit here.

**Choosing alpha:** 25 values from 0.001 to 1000 are tried. For each one,
the model is tested with **leave-one-out**: hide one book, train on the rest,
guess the hidden book's rating, repeat for every book. The alpha with the
smallest error wins (same as scikit-learn's `RidgeCV`).

**Before 8 ratings:** the For you tab shows only a **Rate more books** card
with a progress bar (e.g. 3 / 8) and a button to My Bookshelf. No picks yet,
because the model has too little to learn from. "Rated" = stars, or
"Not for me".

**From 8 ratings:** picks appear. The predicted stars (★ under each cover)
are only shown when the Ridge model's leave-one-out error is **smaller than
"always guess your average"**. Otherwise the picks are ranked by the taste
vector + author + genre scores, without stars.

**3. Find candidate books**

- The app picks **3 authors** at random from your top 6 and **3 genres** at
  random from your top 8. Better-liked ones are more likely to be picked.
- It searches Google Books for each one (genre searches look at a random
  page of results), then drops books already on your shelves and books with
  no cover. That gives up to about 150 candidates.
- Candidates get embeddings too (step 1).

**4. Rank them**

```
score = predicted stars          (or similarity turned into stars, without a model)
      + 0.4 × author score
      + 0.4 × genre score
      + a little randomness       (about ±0.35★, so the order is fresh every launch)
```

- Other editions/translations of the same book are removed: same author
  and similarity of 0.8 or more.
- Under each cover: **★ 4.3** = the stars the model thinks you'd give it.
- The text at the top shows the model's typical error, e.g. "±0.6★".

**5. Show them in rows** (each book appears in only one row)

| Row | What's in it |
| --- | --- |
| **Top picks for you** | The 12 best scores overall (always first) |
| **Because you liked {book}** | Picks closest to one of your 4★+ books (a random one each launch) |
| **More by {author}** | One row per author searched |
| **More in {genre}** | One row per genre searched |
| **New authors for you** | Good picks by authors not on any of your shelves |

After Top picks, the other rows come in random order. A row needs at least
3 books to show.

### Where things live

| File | What it does |
| --- | --- |
| `supabase/functions/embed-books/index.ts` | Edge Function: text → 384 numbers with gte-small; caches in `book_embeddings` |
| `lib/services/embedding_service.dart` | Calls that function from the app; builds each book's text |
| `lib/services/taste_model.dart` | The brain: Ridge model + leave-one-out, taste vector, author and genre scores, ranking |
| `lib/services/recommend_service.dart` | Puts it together: your shelf → model → candidates → ranked rows (+ randomness) |
| `lib/screens/for_you_tab.dart` | The For you screen |
| `test/taste_model_test.dart` | Checks the model learns from fake ratings (`flutter test`) |

Supabase table: `book_embeddings` (`book_id`, `text_hash`, `embedding vector(384)`,
`genres`, `created_at`). Only the Edge Function can read/write it.

### Knobs you can turn

| Setting | File | Default |
| --- | --- | --- |
| Rated books needed before Ridge is used | `taste_model.dart` → `minRatings` | 8 |
| Author / genre bonus (in stars) | `taste_model.dart` → `authorWeight`, `genreWeight` | 0.4 / 0.4 |
| Randomness each launch | `recommend_service.dart` → `_shake` | 0.35 |
| Shelf books used for learning | `recommend_service.dart` → `_maxShelfBooks` | 80 |
