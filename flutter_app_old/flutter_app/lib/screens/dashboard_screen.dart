import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/booknest_repository.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.repository,
    required this.refreshKey,
    super.key,
  });

  final BooknestRepository repository;
  final int refreshKey;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<ShelfBook> _books = const [];
  Map<String, int> _pagesByDay = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        widget.repository.listBooks(),
        widget.repository.readingByDay(),
      ]);
      if (!mounted) return;
      setState(() {
        _books = values[0] as List<ShelfBook>;
        _pagesByDay = values[1] as Map<String, int>;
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Could not load your reading stats.\n$_error',
                textAlign: TextAlign.center,
              ),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    if (_books.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Add and finish a few books and your reading stats will show up here.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final stats = ReadingStats.fromBooks(_books, _pagesByDay);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _statGrid(stats),
          const SizedBox(height: 14),
          _panel(
            context,
            title: 'Reading activity',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heatmap(stats),
                const SizedBox(height: 10),
                Text(
                  stats.yearPages > 0
                      ? '${stats.yearPages} pages in the last year'
                      : 'Update your progress on a book and today gets its first square.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _panel(
            context,
            title: 'Books finished per month',
            child: _monthlyBars(stats),
          ),
          const SizedBox(height: 14),
          _panel(context, title: 'My ratings', child: _ratingBars(stats)),
          const SizedBox(height: 14),
          _panel(
            context,
            title: 'Most-read authors',
            child: stats.authors.isEmpty
                ? const Text('Finish a few books to see your top authors.')
                : _authorBars(stats),
          ),
        ],
      ),
    );
  }

  Widget _statGrid(ReadingStats stats) {
    final items = [
      ('${stats.booksRead}', 'Books read', Icons.auto_stories_outlined),
      ('${stats.pages}', 'Pages read', Icons.menu_book_outlined),
      (
        stats.averageRating == 0
            ? '–'
            : '${stats.averageRating.toStringAsFixed(1)} ★',
        'Average rating',
        Icons.star_outline,
      ),
      ('${stats.reading}', 'Reading now', Icons.bookmark_border),
      ('${stats.streak}', 'Day streak', Icons.local_fire_department_outlined),
      (
        '${stats.pagesPerDay}',
        'Pages / day (30d)',
        Icons.calendar_today_outlined,
      ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.$3, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(height: 5),
                Text(
                  item.$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(item.$2, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _panel(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(letterSpacing: 1, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  Widget _heatmap(ReadingStats stats) {
    final today = _dateOnly(DateTime.now());
    var start = today.subtract(const Duration(days: 364));
    start = start.subtract(Duration(days: (start.weekday) % 7));
    final totalDays = today.difference(start).inDays + 1;
    final columns = (totalDays / 7).ceil();
    final accent = Theme.of(context).colorScheme.secondary;
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 18,
            width: columns * 14,
            child: Row(
              children: List.generate(columns, (week) {
                final day = start.add(Duration(days: week * 7));
                final previous = week == 0
                    ? null
                    : start.add(Duration(days: (week - 1) * 7));
                return SizedBox(
                  width: 14,
                  child: Text(
                    previous == null || previous.month != day.month
                        ? _monthLabel(day.month)
                        : '',
                    style: Theme.of(context).textTheme.labelSmall,
                    overflow: TextOverflow.visible,
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            width: columns * 14,
            height: 98,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                childAspectRatio: 1,
              ),
              itemCount: columns * 7,
              itemBuilder: (context, index) {
                final day = start.add(
                  Duration(days: (index % columns) * 7 + index ~/ columns),
                );
                final pages = stats.dailyPages[day] ?? 0;
                final level = pages <= 0
                    ? 0
                    : pages < 20
                    ? 1
                    : pages < 50
                    ? 2
                    : pages < 100
                    ? 3
                    : 4;
                return Tooltip(
                  message: '$pages pages read on ${_dateLabel(day)}',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: level == 0
                          ? track
                          : accent.withValues(alpha: 0.25 + level * 0.18),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Less'),
              const SizedBox(width: 4),
              for (final alpha in [0.25, 0.43, 0.61, 0.79, 0.97])
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              const Text('More'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthlyBars(ReadingStats stats) {
    final maximum = stats.monthlyBooks.fold<int>(
      1,
      (max, item) => item.count > max ? item.count : max,
    );
    return SizedBox(
      height: 158,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: stats.monthlyBooks.map((item) {
          final height = item.count == 0 ? 2.0 : 100 * item.count / maximum;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    item.count == 0 ? '' : '${item.count}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 3),
                  Container(
                    height: height,
                    constraints: const BoxConstraints(maxWidth: 24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _ratingBars(ReadingStats stats) {
    final maxCount = stats.ratingCounts.values.fold<int>(
      1,
      (max, count) => count > max ? count : max,
    );
    return Column(
      children: [
        for (var rating = 5; rating >= 1; rating--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(width: 48, child: Text('$rating ★')),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: stats.ratingCounts[rating]! / maxCount,
                      minHeight: 10,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${stats.ratingCounts[rating]}',
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _authorBars(ReadingStats stats) {
    final maxCount = stats.authors.fold<int>(
      1,
      (max, author) => author.count > max ? author.count : max,
    );
    return Column(
      children: stats.authors.map((author) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                child: Text(
                  author.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: author.count / maxCount,
                    minHeight: 10,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ),
              ),
              SizedBox(
                width: 32,
                child: Text('${author.count}', textAlign: TextAlign.end),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _monthLabel(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];

  String _dateLabel(DateTime day) =>
      '${_monthLabel(day.month)} ${day.day}, ${day.year}';

  DateTime _dateOnly(DateTime day) => DateTime(day.year, day.month, day.day);
}
