import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../models/community.dart';
import '../models/shelf_book.dart';
import '../services/community_service.dart';
import '../widgets/pill_tab_bar.dart';

/// Readers' notes for one book: the switch to share your own notes
/// (without your name) at the top, then other readers' notes by page.
class ReadersNotesPage extends StatefulWidget {
  const ReadersNotesPage({required this.entry, super.key});

  final ShelfBook entry;

  @override
  State<ReadersNotesPage> createState() => _ReadersNotesPageState();
}

class _ReadersNotesPageState extends State<ReadersNotesPage> {
  static const _firstShown = 10;

  final _service = CommunityService();

  bool? _sharing; // null while loading
  List<ReaderNote> _notes = [];
  bool _loading = true;
  bool _showAll = false;
  String? _error;

  /// Still reading: only notes up to your page are shown.
  bool get _reading => widget.entry.shelf == 'Reading';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final sharing = await _service.sharesNotes(widget.entry.id);
      final notes = await _service.readersNotes(widget.entry.id);
      if (!mounted) return;
      setState(() {
        _sharing = sharing;
        _notes = notes;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setSharing(bool on) async {
    final before = _sharing;
    setState(() => _sharing = on);
    try {
      await _service.setShareNotes(widget.entry.id, on);
      if (!mounted) return;
      _showMessage(
        tr(
          context,
          on
              ? 'Your notes for this book are shared without your name.'
              : 'Your notes for this book are private again.',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _sharing = before);
      _showMessage('${tr(context, 'Something went wrong:')} $error');
    }
  }

  Future<void> _report(ReaderNote note) async {
    setState(() => _notes = [..._notes]..remove(note));
    try {
      await _service.reportNote(note);
      if (!mounted) return;
      _showMessage(tr(context, 'Thanks for reporting. This note is hidden.'));
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Something went wrong:')} $error');
      await _load();
    }
  }

  Future<void> _hideWriter(ReaderNote note) async {
    setState(() => _notes = [..._notes]..remove(note));
    try {
      await _service.hideNoteWriter(note);
      await _load();
      if (!mounted) return;
      _showMessage(
        tr(context, "You won't see anything from this reader again."),
      );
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
    final shown = _showAll ? _notes : _notes.take(_firstShown).toList();

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, "Readers' notes"))),
      body: ListView(
        padding: withTabBarSpace(context, const EdgeInsets.all(16)),
        children: [
          Text(widget.entry.book.title, style: theme.textTheme.titleMedium),
          Text(
            tr(context, 'Quiet thoughts from other readers, by page'),
            style: muted,
          ),
          const SizedBox(height: 12),
          _ShareCard(
            value: _sharing,
            onChanged: _sharing == null ? null : _setSharing,
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(
              "${tr(context, "Could not load readers' notes:")} $_error",
              style: muted,
            )
          else ...[
            if (_reading)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        trf(
                          context,
                          'Showing notes up to page {page}, so nothing gets spoiled.',
                          {'page': '${widget.entry.pagesRead}'},
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_notes.isEmpty)
              _Hint(
                icon: Icons.auto_stories_outlined,
                text: tr(
                  context,
                  _reading
                      ? 'No shared notes up to your page yet.'
                      : 'No shared notes for this book yet.',
                ),
              ),
            for (final note in shown) ...[
              _ReaderNoteCard(
                note: note,
                onReport: () => _report(note),
                onHideWriter: () => _hideWriter(note),
              ),
              const SizedBox(height: 10),
            ],
            if (_notes.length > _firstShown)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _showAll = !_showAll),
                  child: Text(
                    tr(context, _showAll ? 'Show less' : 'Show more'),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// "Share my notes for this book" switch with a one-line explanation.
class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.value, required this.onChanged});

  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = value ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  on ? Icons.people_outline : Icons.lock_outline,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(context, 'Share my notes anonymously'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Switch(value: on, onChanged: onChanged),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                tr(
                  context,
                  on
                      ? 'Your notes for this book appear here without your name. Readers still reading only see notes up to their page. Turn off any time.'
                      : 'Your notes for this book are private. Turn this on to share them here without your name.',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outline;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// One shared note: the words, the page, and a ⋮ menu.
class _ReaderNoteCard extends StatelessWidget {
  const _ReaderNoteCard({
    required this.note,
    required this.onReport,
    required this.onHideWriter,
  });

  final ReaderNote note;
  final VoidCallback onReport;
  final VoidCallback onHideWriter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: theme.colorScheme.outlineVariant, width: 4),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  note.body,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                  ),
                ),
                if (note.page != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'p. ${note.page}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (value) =>
                value == 'report' ? onReport() : onHideWriter(),
            itemBuilder: (context) => [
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
    );
  }
}
