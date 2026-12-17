import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../models/community.dart';
import '../models/shelf_book.dart';
import '../services/community_service.dart';
import '../widgets/pill_tab_bar.dart';
import '../widgets/star_rating.dart';

/// Share your thoughts: one short comment per reader per book, shown with
/// their stars (or a "Reading" tag). No names, likes or replies.
/// Spoilers are blurred until you tap them.
class ShareThoughtsPage extends StatefulWidget {
  const ShareThoughtsPage({required this.entry, super.key});

  final ShelfBook entry;

  @override
  State<ShareThoughtsPage> createState() => _ShareThoughtsPageState();
}

class _ShareThoughtsPageState extends State<ShareThoughtsPage> {
  final _service = CommunityService();
  final _body = TextEditingController();

  MyComment? _mine;
  List<BookComment> _comments = [];
  bool _loading = true;
  bool _busy = false;
  bool _editing = false; // true = composer shown even though you posted
  bool _spoiler = false; // "Contains spoilers" box
  bool _nudge = false; // "This might have spoilers" line is showing
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await _service.myComment(widget.entry.id);
      final comments = await _service.comments(widget.entry.id);
      if (!mounted) return;
      setState(() {
        _mine = mine;
        _comments = comments;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Post (or save) your comment. If it looks like it might spoil and the
  /// box isn't ticked, ask once with a gentle line instead of a pop-up.
  Future<void> _post({bool anyway = false}) async {
    final body = _body.text.trim();
    if (body.isEmpty || _busy) return;
    if (!anyway && !_spoiler && mightSpoil(body)) {
      setState(() => _nudge = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _service.saveComment(
        widget.entry.id,
        _mine,
        body,
        spoiler: _spoiler,
      );
      await _load();
      if (!mounted) return;
      setState(() {
        _editing = false;
        _nudge = false;
      });
      _showMessage(tr(context, 'Thanks for sharing your thoughts.'));
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Something went wrong:')} $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _edit() {
    final mine = _mine;
    if (mine == null) return;
    setState(() {
      _body.text = mine.body;
      _spoiler = mine.spoiler;
      _nudge = false;
      _editing = true;
    });
  }

  Future<void> _delete() async {
    final mine = _mine;
    if (mine == null) return;
    setState(() => _busy = true);
    try {
      await _service.deleteComment(mine);
      _body.clear();
      _spoiler = false;
      await _load();
      if (!mounted) return;
      _showMessage(tr(context, 'Your thoughts were removed.'));
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Something went wrong:')} $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Runs a report / spoiler mark / hide, removing or blurring right away.
  Future<void> _act(
    BookComment comment,
    Future<void> Function(BookComment) action,
    String done, {
    bool remove = true,
  }) async {
    setState(() {
      _comments = [
        for (final c in _comments)
          if (c.id != comment.id)
            c
          else if (!remove)
            BookComment(
              id: c.id,
              body: c.body,
              rating: c.rating,
              reading: c.reading,
              spoiler: true,
            ),
      ];
    });
    try {
      await action(comment);
      if (!mounted) return;
      _showMessage(done);
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Something went wrong:')} $error');
      await _load();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.outline,
    );
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Share your thoughts'))),
      body: ListView(
        padding: withTabBarSpace(context, const EdgeInsets.all(16)),
        children: [
          Text(widget.entry.book.title, style: theme.textTheme.titleMedium),
          Text(
            tr(context, 'No names, no likes, no replies. Just thoughts.'),
            style: muted,
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _mine != null && !_editing ? _myCard(theme) : _composer(theme),
            const SizedBox(height: 20),
            if (_error != null)
              Text(
                '${tr(context, 'Something went wrong:')} $_error',
                style: muted,
              )
            else if (_comments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  tr(
                    context,
                    'No one has shared their thoughts on this book yet.',
                  ),
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              )
            else
              for (final comment in _comments) ...[
                _CommentCard(
                  key: ValueKey('c-${comment.id}-${comment.spoiler}'),
                  comment: comment,
                  onMarkSpoiler: () => _act(
                    comment,
                    _service.markSpoiler,
                    tr(context, 'Marked as a spoiler.'),
                    remove: false,
                  ),
                  onReport: () => _act(
                    comment,
                    _service.reportComment,
                    tr(
                      context,
                      'Thanks for reporting. This comment is hidden.',
                    ),
                  ),
                  onHideWriter: () => _act(
                    comment,
                    _service.hideCommentWriter,
                    tr(
                      context,
                      "You won't see anything from this reader again.",
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ],
      ),
    );
  }

  /// Your posted comment, with Edit and Delete.
  Widget _myCard(ThemeData theme) {
    final mine = _mine!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  tr(context, 'Your thoughts'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(width: 8),
                _StarsOrReading(
                  rating: widget.entry.rating,
                  reading: widget.entry.shelf == 'Reading',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(mine.body, style: theme.textTheme.bodyLarge),
            if (mine.spoiler) ...[
              const SizedBox(height: 6),
              Text(
                tr(context, 'Marked as containing spoilers'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _busy ? null : _edit,
                  child: Text(tr(context, 'Edit')),
                ),
                TextButton(
                  onPressed: _busy ? null : _delete,
                  child: Text(tr(context, 'Delete')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Write box, "Contains spoilers" box, the gentle spoiler line, Post.
  Widget _composer(ThemeData theme) {
    final reading = widget.entry.shelf == 'Reading';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: _body,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    tr(context, 'Your thoughts'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(width: 8),
                  _StarsOrReading(
                    rating: widget.entry.rating,
                    reading: reading,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _body,
                minLines: 3,
                maxLines: 8,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_nudge) setState(() => _nudge = false);
                },
                decoration: InputDecoration(
                  hintText: tr(
                    context,
                    reading
                        ? 'How is it going so far?'
                        : 'What did you think of this book?',
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              Row(
                children: [
                  Checkbox(
                    value: _spoiler,
                    onChanged: (v) => setState(() {
                      _spoiler = v ?? false;
                      _nudge = false;
                    }),
                  ),
                  Expanded(child: Text(tr(context, 'Contains spoilers'))),
                ],
              ),
              if (_nudge)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(
                          context,
                          'This might give part of the story away. Tick "Contains spoilers" so it\'s blurred, or post it as is.',
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _post(anyway: true),
                          child: Text(tr(context, 'Post as is')),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_editing)
                    TextButton(
                      onPressed: () => setState(() {
                        _editing = false;
                        _nudge = false;
                      }),
                      child: Text(tr(context, 'Cancel')),
                    ),
                  const SizedBox(width: 4),
                  FilledButton(
                    // The app theme makes buttons full width; not in a row.
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: _busy || _body.text.trim().isEmpty
                        ? null
                        : _post,
                    child: Text(tr(context, _editing ? 'Save' : 'Post')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small stars, or a "Reading" tag for someone still reading,
/// or nothing if they haven't rated it.
class _StarsOrReading extends StatelessWidget {
  const _StarsOrReading({required this.rating, required this.reading});

  final double rating;
  final bool reading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (reading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '📖 ${tr(context, 'Reading')}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      );
    }
    if (rating <= 0) return const SizedBox.shrink();
    return StarRating(rating: rating, size: 16);
  }
}

/// One reader's comment. Blurred if it's a spoiler, until you tap it.
class _CommentCard extends StatefulWidget {
  const _CommentCard({
    required this.comment,
    required this.onMarkSpoiler,
    required this.onReport,
    required this.onHideWriter,
    super.key,
  });

  final BookComment comment;
  final VoidCallback onMarkSpoiler;
  final VoidCallback onReport;
  final VoidCallback onHideWriter;

  @override
  State<_CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<_CommentCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.comment;
    final hidden = c.spoiler && !_revealed;
    final text = Text(c.body, style: theme.textTheme.bodyLarge);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StarsOrReading(rating: c.rating, reading: c.reading),
              const Spacer(),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20),
                onSelected: (value) => switch (value) {
                  'spoiler' => widget.onMarkSpoiler(),
                  'report' => widget.onReport(),
                  _ => widget.onHideWriter(),
                },
                itemBuilder: (context) => [
                  if (!c.spoiler)
                    PopupMenuItem(
                      value: 'spoiler',
                      child: Text(tr(context, 'Mark as spoiler')),
                    ),
                  PopupMenuItem(
                    value: 'report',
                    child: Text(tr(context, 'Report')),
                  ),
                  PopupMenuItem(
                    value: 'hide',
                    child: Text(tr(context, 'Hide this reader')),
                  ),
                ],
              ),
            ],
          ),
          if (!hidden)
            Padding(padding: const EdgeInsets.only(right: 10), child: text)
          else
            GestureDetector(
              onTap: () => setState(() => _revealed = true),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: text,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr(context, 'Spoiler, tap to show'),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
