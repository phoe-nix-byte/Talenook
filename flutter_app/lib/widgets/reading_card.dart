import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../models/shelf_book.dart';
import 'book_cover.dart';

/// A book you're reading on My Bookshelf: cover, progress, and
/// "Update page" (a small page box right in the card) or remove.
class ReadingCard extends StatefulWidget {
  const ReadingCard({
    required this.item,
    required this.onOpen,
    required this.onSave,
    required this.onRemove,
    super.key,
  });

  final ShelfBook item;
  final VoidCallback onOpen;
  final ValueChanged<int> onSave;
  final VoidCallback onRemove;

  @override
  State<ReadingCard> createState() => _ReadingCardState();
}

class _ReadingCardState extends State<ReadingCard> {
  bool _editing = false;
  late final _page = TextEditingController(text: '${widget.item.pagesRead}');

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _save() {
    final page = int.tryParse(_page.text.trim());
    if (page == null || page < 0) return;
    widget.onSave(page);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final pages = item.book.pages;
    final read = item.pagesRead;
    final percent = pages > 0 ? (read * 100 / pages).floor().clamp(0, 100) : 0;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onOpen,
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(url: item.book.coverUrl, width: 72, height: 108),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            item.book.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium,
                          ),
                          const SizedBox(height: 12),
                          if (pages > 0) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: percent / 100,
                                minHeight: 6,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          // "Page 90 of 316" on the left, "28%" on the right.
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pages > 0
                                      ? trf(context, 'Page {read} of {pages}', {
                                          'read': '$read',
                                          'pages': '$pages',
                                        })
                                      : trf(context, 'On page {read}', {
                                          'read': '$read',
                                        }),
                                  style: text.bodySmall,
                                ),
                              ),
                              if (pages > 0)
                                Text(
                                  '$percent%',
                                  style: text.labelLarge?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _editing ? _editor(pages, colors) : _actions(colors),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Update page" on the left, a small trash button on the right.
  Widget _actions(ColorScheme colors) {
    return Row(
      children: [
        TextButton.icon(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.only(right: 8),
            visualDensity: VisualDensity.compact,
          ),
          onPressed: () => setState(() => _editing = true),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(tr(context, 'Update page')),
        ),
        const Spacer(),
        IconButton(
          tooltip: tr(context, 'Remove'),
          visualDensity: VisualDensity.compact,
          onPressed: widget.onRemove,
          icon: Icon(Icons.delete_outline, color: colors.outline),
        ),
      ],
    );
  }

  /// [ 90 / 316 ]  ✕  [Save], all on one line.
  Widget _editor(int pages, ColorScheme colors) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _page,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: colors.surface,
                hintText: tr(context, 'Page'),
                suffixText: pages > 0 ? '/ $pages' : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _save(),
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Cancel'),
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() {
              _editing = false;
              _page.text = '${widget.item.pagesRead}';
            }),
            icon: const Icon(Icons.close),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: _save,
            child: Text(tr(context, 'Save')),
          ),
        ],
      ),
    );
  }
}
