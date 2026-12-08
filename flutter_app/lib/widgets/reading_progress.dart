import 'package:material_ui/material_ui.dart';

class ReadingProgress extends StatelessWidget {
  const ReadingProgress({
    required this.pages,
    required this.pagesRead,
    super.key,
  });

  final int pages;
  final int pagesRead;

  @override
  Widget build(BuildContext context) {
    final current = pages > 0 ? pagesRead.clamp(0, pages) : 0;
    final percent = pages > 0 ? (current * 100 / pages).round() : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: pages > 0 ? current / pages : 0,
            minHeight: 8,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          pages > 0
              ? '$current / $pages pages · $percent% complete · ${pages - current} remaining'
              : 'Add the total page count to track your progress.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}