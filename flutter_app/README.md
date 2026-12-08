# Booknest Flutter app

The Flutter app ports the Streamlit bookshelf, Open Library search, personalized
recommendations, and reading dashboard to Flutter. Shelf data and reading logs
are stored in Supabase; book search and recommendations use the Open Library
API.

## Set up Supabase

1. Create a Supabase project and enable email/password authentication.
2. Run [`supabase/schema.sql`](supabase/schema.sql) in the Supabase SQL Editor.
3. Configure the project URL and publishable key at run time. Do not put a
   service-role key in the app.

From the repository root, run:

```sh
cd flutter_app
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

For web, use the same defines with `flutter run -d chrome` or `flutter build
web`. Email confirmation requirements follow the Supabase project's Auth
settings.

The existing Streamlit SQLite database is not imported automatically. The
Flutter app starts with the Supabase bookshelf for the signed-in account.
