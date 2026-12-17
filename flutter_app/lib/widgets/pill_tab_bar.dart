import 'package:material_ui/material_ui.dart';

/// One tab in [PillTabBar].
class PillTab {
  const PillTab({required this.icon, this.selectedIcon, required this.label});

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

/// Talenook's bottom tab bar: a rounded pill that floats a little above the
/// bottom edge, with a darker pill sliding behind the tab you're on.
///
/// Colors come from the theme, so light and dark mode both follow
/// app_colors.dart.
class PillTabBar extends StatelessWidget {
  const PillTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.showLabels = true,
  });

  final List<PillTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Profile > Settings > "Show tab names".
  final bool showLabels;

  static const _inset = 4.0; // space between the bar's edge and the pill

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final barHeight = showLabels ? 62.0 : 54.0;

    // The bar is the card color; the selected pill is the brand brown.
    final barColor = colors.surfaceContainerHighest;
    final pillColor = colors.primary;
    final onPill = colors.onPrimary;
    final idle = colors.onSurface.withValues(alpha: 0.72);

    // Sits above the iPhone home indicator, never closer than 12 to the edge.
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, bottom > 0 ? bottom : 12),
      child: Container(
        height: barHeight,
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: BorderRadius.circular(barHeight / 2),
          border: Border.all(
            color: colors.onSurface.withValues(alpha: dark ? 0.10 : 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(_inset),
        child: LayoutBuilder(
          builder: (context, box) {
            final tabWidth = box.maxWidth / tabs.length;
            return Stack(
              children: [
                // The selected pill slides to the tab you tap.
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  left: tabWidth * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: tabWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: pillColor,
                      borderRadius: BorderRadius.circular(barHeight / 2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: _TabButton(
                          tab: tabs[i],
                          selected: i == selectedIndex,
                          showLabel: showLabels,
                          color: i == selectedIndex ? onPill : idle,
                          radius: barHeight / 2,
                          onTap: () => onSelected(i),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.showLabel,
    required this.color,
    required this.radius,
    required this.onTap,
  });

  final PillTab tab;
  final bool selected;
  final bool showLabel;
  final Color color;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      selected ? (tab.selectedIcon ?? tab.icon) : tab.icon,
      color: color,
      size: showLabel ? 22 : 24,
    );

    final content = showLabel
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 2),
              // Shrinks a long name instead of wrapping it.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          )
        : Center(child: icon);

    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: content,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      // With names hidden, a long press still tells you which tab it is.
      child: showLabel ? button : Tooltip(message: tab.label, child: button),
    );
  }
}

/// Pages scroll behind the floating tab bar. Use this for a scrolling page's
/// padding so its last item can still scroll up above the bar:
///   padding: withTabBarSpace(context, const EdgeInsets.all(16)),
EdgeInsets withTabBarSpace(BuildContext context, EdgeInsets padding) => padding
    .copyWith(bottom: padding.bottom + MediaQuery.paddingOf(context).bottom);
