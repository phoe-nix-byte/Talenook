import 'package:material_ui/material_ui.dart';

/// Five stars with half stars. Tap the left half of a star for .5,
/// the right half for a whole star, and your current rating again to clear it.
/// Leave [onChanged] out to just show a rating.
class StarRating extends StatelessWidget {
  const StarRating({
    required this.rating,
    this.onChanged,
    this.size = 24,
    super.key,
  });

  final double rating;
  final ValueChanged<double>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onChanged == null
                ? null
                : (details) {
                    final half = details.localPosition.dx < size / 2;
                    final value = i + (half ? 0.5 : 1.0);
                    onChanged!(value == rating ? 0 : value);
                  },
            child: Icon(
              rating >= i + 1
                  ? Icons.star_rounded
                  : rating >= i + 0.5
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: color,
            ),
          ),
      ],
    );
  }
}
