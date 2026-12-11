import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/booknest_repository.dart';
import '../services/open_library_service.dart';
import '../widgets/recommendation_card.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({
    required this.repository,
    required this.refreshKey,
    required this.onShelfChanged,
    super.key,
  });

  final BooknestRepository repository;
  final int refreshKey;
  final VoidCallback onShelfChanged;

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  final _service = OpenLibraryService();
  List<Recommendation> _recommendations = const [];
  Set<String> _owned = {};
  bool _loading = true;
  bool _adding = false;
  String? _error;
  bool _hasProfile = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant RecommendationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shelf = await widget.repository.listBooks();
      final liked = shelf.where((book) =>
          (book.status == 'Read' || book.status == 'Reading') &&
          book.rating >= 4);
      final hasProfile =
          liked.isNotEmpty || shelf.any((book) =>
              (book.status == 'Read' || book.status == 'Reading') &&
              book.rating == 0);
      final recommendations = hasProfile
          ? await _service.recommend(shelf)
          : const <Recommendation>[];
      if (!mounted) return;
      setState(() {
        _recommendations = recommendations;
        _owned = shelf.map((book) => book.book.olid).toSet();
        _hasProfile = hasProfile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _add(Recommendation recommendation) async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final added = await widget.repository
          .addBook(recommendation.book, 'Want to read');
      if (!mounted) return;
      setState(() {
        _adding = false;
        if (added) _owned.add(recommendation.book.olid);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(added
              ? 'Added "${recommendation.book.title}" to Want to read.'
              : 'This book is already on your bookshelf.'),
        ),
      );
      if (added) widget.onShelfChanged();
    } catch (error) {
      if (!mounted) return;
      setState(() => _adding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add book: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _recommendations
        .where((recommendation) => !_owned.contains(recommendation.book.olid))
        .toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            'Picked from the subjects of books you’ve enjoyed.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null) ...[
            Text('Could not find recommendations: $_error'),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ] else if (!_hasProfile)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Rate a few books you’ve read (4 stars or higher) and picks for you will show up here.',
                textAlign: TextAlign.center,
              ),
            )
          else if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No new recommendations right now.'),
            )
          else
            ...visible.map((recommendation) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: RecommendationCard(
                    recommendation: recommendation,
                    onAdd: _adding ? () {} : () => _add(recommendation),
                  ),
                )),
        ],
      ),
    );
  }
}