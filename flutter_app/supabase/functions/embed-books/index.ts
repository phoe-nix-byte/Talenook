// Edge Function "embed-books" (version 2): turns book texts into embeddings
// and remembers each book's genres.
//
// Request body: { "books": [ { "id": "gb:abc", "text": "Title. by Author. ...", "genres": ["Thrillers"] },
//                            { "id": "gb:xyz" } ] }
//   - with "text": returns the embedding (from the cache, or made now).
//   - without "text": only looks in the cache (for books you already have).
// Response: { "vectors": { id: [384 numbers] }, "genres": { id: [...] },
//             "missing": [ids not found or not embedded], "cached": 3, "new": 2 }
import { createClient } from 'npm:@supabase/supabase-js@2';

const model = new Supabase.ai.Session('gte-small');
const MAX_BOOKS = 100; // per request
const MAX_NEW = 20; // new embeddings per request (keeps it under the time limit)

function serviceKey(): string {
  const keys = Deno.env.get('SUPABASE_SECRET_KEYS');
  if (keys) {
    const first = Object.values(JSON.parse(keys))[0];
    if (typeof first === 'string') return first;
  }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
}

const db = createClient(Deno.env.get('SUPABASE_URL')!, serviceKey());

async function sha1(text: string): Promise<string> {
  const bytes = await crypto.subtle.digest('SHA-1', new TextEncoder().encode(text));
  return Array.from(new Uint8Array(bytes))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

type Item = { id: string; text?: string; genres?: string[] };

Deno.serve(async (req) => {
  try {
    const body = await req.json();
    const books: Item[] = (body.books ?? [])
      .filter((b: any) => typeof b?.id === 'string')
      .slice(0, MAX_BOOKS);
    if (books.length === 0) {
      return Response.json({ vectors: {}, genres: {}, missing: [], cached: 0, new: 0 });
    }

    const hashes = await Promise.all(
      books.map((b) => (b.text?.trim() ? sha1(`gte-small|${b.text}`) : Promise.resolve(''))),
    );

    // 1. Look up books we already embedded.
    const { data: rows, error } = await db
      .from('book_embeddings')
      .select('book_id, text_hash, embedding, genres')
      .in('book_id', books.map((b) => b.id));
    if (error) throw error;
    const saved = new Map((rows ?? []).map((r) => [r.book_id, r]));

    const vectors: Record<string, number[]> = {};
    const genres: Record<string, string[]> = {};
    const missing: string[] = [];
    const toSave: { book_id: string; text_hash: string; embedding: string; genres: string[] }[] = [];
    let cached = 0;

    for (let i = 0; i < books.length; i++) {
      const book = books[i];
      const hit = saved.get(book.id);
      const hasText = !!book.text?.trim();
      // Cache hit: same text, or a lookup-only request.
      if (hit && (!hasText || hit.text_hash === hashes[i])) {
        vectors[book.id] = JSON.parse(hit.embedding);
        genres[book.id] = hit.genres ?? [];
        cached++;
        continue;
      }
      if (!hasText || toSave.length >= MAX_NEW) {
        missing.push(book.id);
        continue;
      }
      // 2. Embed it now.
      const output = (await model.run(book.text!, { mean_pool: true, normalize: true })) as number[];
      const vector = Array.from(output);
      vectors[book.id] = vector;
      genres[book.id] = book.genres ?? [];
      toSave.push({
        book_id: book.id,
        text_hash: hashes[i],
        embedding: JSON.stringify(vector),
        genres: book.genres ?? [],
      });
    }

    // 3. Save the new ones for next time.
    if (toSave.length > 0) {
      const { error: saveError } = await db.from('book_embeddings').upsert(toSave);
      if (saveError) throw saveError;
    }

    return Response.json({ vectors, genres, missing, cached, new: toSave.length });
  } catch (error) {
    return Response.json({ error: String((error as any)?.message ?? error) }, { status: 500 });
  }
});
