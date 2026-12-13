import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../models/book.dart';
import '../services/recommend_service.dart';
import '../widgets/book_cover.dart';
import 'book_page.dart';

/// For you tab: rows of book picks based on the books you rated.
/// Tap a book to open its page (and add it to a shelf there).
class ForYouTab extends StatefulWidget {
  const ForYouTab({super.key});

  @override
  State<ForYouTab> createState() => _ForYouTabState();
}

class _ForYouTabState extends State<ForYouTab> {
  final _service = RecommendService();
  List<RecRow>? _rows; // null while loading
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _rows = null;
      _error = null;
    });
    try {
      final rows = await _service.forYou();
      if (mounted) setState(() => _rows = rows);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _open(Book book) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => BookPage(book: book)));
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    if (_error != null) {
      return _Message(
        text: '${tr(context, 'Could not load picks for you.')}\n$_error',
        onRetry: _load,
      );
    }
    if (rows == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(tr(context, 'Finding books for you...')),
          ],
        ),
      );
    }
    if (rows.isEmpty) {
      return _Message(
        text: tr(
          context,
          'Put a few books you liked on Read and rate them, and picks for you will show up here.',
        ),
        onRetry: _load,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final row in rows) _row(row),
          Center(
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(tr(context, 'Refresh picks')),
            ),
          ),
        ],
      ),
    );
  }

  /// One row: a title, then covers you can scroll sideways.
  Widget _row(RecRow row) {
    final title = row.kind == 'author'
        ? trf(context, 'More by {name}', {'name': row.name})
        : trf(context, 'More in {name}', {'name': row.name});
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: row.books.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final book = row.books[index];
                return SizedBox(
                  width: 100,
                  child: InkWell(
                    onTap: () => _open(book),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BookCover(url: book.coverUrl, width: 100, height: 150),
                        const SizedBox(height: 6),
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 48),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            TextButton(
              onPressed: onRetry,
              child: Text(tr(context, 'Try again')),
            ),
          ],
        ),
      ),
    );
  }
}
