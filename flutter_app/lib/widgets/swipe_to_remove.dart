import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart'
    show GestureRecognizerFactoryWithHandlers, PointerDeviceKind;

import '../l10n/tr.dart';

import 'swipe_back.dart';

/// iOS-style row: swipe left to show a red "Remove" button behind it,
/// tap it to remove. Swipe right (or tap the row) to close it again.
/// Put a Card with `margin: EdgeInsets.zero` inside and give the spacing
/// here as [margin], so the red part lines up with the card.
class SwipeToRemove extends StatefulWidget {
  const SwipeToRemove({
    required this.child,
    required this.onRemove,
    this.margin = EdgeInsets.zero,
    this.radius = 12,
    super.key,
  });

  final Widget child;
  final VoidCallback onRemove;
  final EdgeInsetsGeometry margin;
  final double radius;

  @override
  State<SwipeToRemove> createState() => _SwipeToRemoveState();
}

class _SwipeToRemoveState extends State<SwipeToRemove>
    with SingleTickerProviderStateMixin {
  static const _actionWidth = 88.0;

  // 0 = closed, 1 = Remove button fully showing.
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details) {
    _open.value -= (details.primaryDelta ?? 0) / _actionWidth;
  }

  void _release(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final open = speed < -300 || (speed <= 300 && _open.value > 0.5);
    open ? _open.forward() : _open.reverse();
  }

  void _remove() {
    _open.value = 0;
    widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: widget.margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            // The red Remove button, waiting behind the row.
            // Hidden while closed, so no red peeks out at the round corners.
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _open,
                builder: (context, child) =>
                    _open.value == 0 ? const SizedBox.shrink() : child!,
                child: ColoredBox(
                  color: colors.error,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: _actionWidth,
                      height: double.infinity,
                      child: InkWell(
                        onTap: _remove,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.delete_outline, color: colors.onError),
                            const SizedBox(height: 4),
                            Text(
                              tr(context, 'Remove'),
                              style: TextStyle(
                                color: colors.onError,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // The row itself, sliding left as you swipe.
            RawGestureDetector(
              gestures: {
                OneWayDragRecognizer:
                    GestureRecognizerFactoryWithHandlers<OneWayDragRecognizer>(
                      () => OneWayDragRecognizer(
                        supportedDevices: const {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.stylus,
                        },
                        accepts: (direction) =>
                            direction < 0 || _open.value > 0,
                      ),
                      (recognizer) => recognizer
                        ..onUpdate = _drag
                        ..onEnd = _release,
                    ),
              },
              child: AnimatedBuilder(
                animation: _open,
                builder: (context, child) => Transform.translate(
                  offset: Offset(-_open.value * _actionWidth, 0),
                  child: Stack(
                    children: [
                      child!,
                      // While open, a tap on the row just closes it.
                      if (_open.value > 0)
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _open.reverse,
                          ),
                        ),
                    ],
                  ),
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
