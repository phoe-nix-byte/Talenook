import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';

/// Talenook's search bar: a ✕ that clears what you typed, and a round
/// search button on the right. Pressing the button (or the keyboard's
/// search key) runs the search and closes the keyboard. Tapping anywhere
/// outside the bar also closes the keyboard.
class SearchField extends StatelessWidget {
  const SearchField({
    required this.controller,
    required this.hintText,
    this.prefixIcon = Icons.search,
    this.onChanged,
    this.onSearch,
    this.onClear,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData prefixIcon;

  /// Called on every keystroke.
  final ValueChanged<String>? onChanged;

  /// Called when the search button or the keyboard's search key is pressed.
  final ValueChanged<String>? onSearch;

  /// Called after the ✕ cleared the text, so the screen can clear results.
  final VoidCallback? onClear;

  void _search(BuildContext context) {
    FocusScope.of(context).unfocus(); // closes the keyboard
    onSearch?.call(controller.text);
  }

  void _clear() {
    controller.clear();
    onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: (_) => _search(context),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        prefixIcon: Icon(prefixIcon),
        hintText: hintText,
        // Rebuilds only the buttons when the text changes, so the ✕
        // shows up as soon as there is something to clear.
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (controller.text.isNotEmpty)
                IconButton(
                  tooltip: tr(context, 'Clear'),
                  icon: const Icon(Icons.close),
                  onPressed: _clear,
                ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: IconButton.filled(
                  tooltip: tr(context, 'Search'),
                  icon: const Icon(Icons.arrow_forward),
                  iconSize: 20,
                  visualDensity: VisualDensity.compact,
                  // Set explicitly: the text field would otherwise paint
                  // the arrow in its own grey-brown icon color.
                  style: IconButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                  ),
                  onPressed: () => _search(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
