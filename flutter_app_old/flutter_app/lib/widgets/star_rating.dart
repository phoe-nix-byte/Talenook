import 'package:material_ui/material_ui.dart';

class StarRating extends StatelessWidget {
  const StarRating({
    required this.rating,
    this.onChanged,
    this.size = 22,
    super.key,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final value = index + 1;
        return GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(value),
          child: Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Icon(
              value <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        );
      }),
    );
  }
}