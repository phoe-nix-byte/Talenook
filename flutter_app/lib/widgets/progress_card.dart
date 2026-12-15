import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../models/shelf_book.dart';

/// "Reading progress" on the book page of a Currently reading book:
/// progress bar, "Page x of y" + %, and "Update page" with the same
/// one-line page box as the reading card on My Bookshelf.
class ProgressCard extends StatefulWidget {
  const ProgressCard({
    required this.item,
    required this.onSave,
    this.busy = false,
    super.key,
  });

  final ShelfBook item;
  final ValueChanged<int> onSave;
  final bool busy;

  @override
  State<ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<ProgressCard> {
  bool _editing = false;
  late final _page = TextEditingController(text: '${widget.item.pagesRead}');

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _save() {
    final page = int.tryParse(_page.text.trim());
    if (page == null || page < 0 || widget.busy) return;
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
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(context, 'Reading progress'),
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 10),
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
            const SizedBox(height: 6),
            _editing
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _editor(pages, colors),
                  )
                : TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(right: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => setState(() => _editing = true),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(tr(context, 'Update page')),
                  ),
          ],
        ),
      ),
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
          // minimumSize matters: the theme makes FilledButtons full width.
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: widget.busy ? null : _save,
            child: Text(tr(context, 'Save')),
          ),
        ],
      ),
    );
  }
}
