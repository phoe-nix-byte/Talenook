import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [page] in the current tab with "swipe right to go back".
///
/// Use this instead of `Navigator.of(context).push(MaterialPageRoute(...))`.
Future<T?> openPage<T>(BuildContext context, Widget page) {
  return Navigator.of(context)
      .push(SwipeBackPageRoute<T>(builder: (_) => page));
}

/// A normal page, plus: swipe right from ANYWHERE on the page to go back,
/// like iOS 26 does. (Plain Flutter pages only react to the left edge.)
///
/// The page follows your finger. Let go past halfway, or flick, and it
/// closes; otherwise it slides back. Sideways swipes that something on the
/// page wants for itself (a book row's swipe-left Remove, a sideways list,
/// a text field) still go to that thing first.
class SwipeBackPageRoute<T> extends MaterialPageRoute<T> {
  SwipeBackPageRoute({required super.builder, super.settings});

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // The detector goes around the transition (not inside it), so it stays
    // put while Android's back animation rebuilds the page during a swipe.
    return _SwipeBackDetector(
      route: this,
      child: super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      ),
    );
  }

  bool _dragging = false;

  void _dragStart() {
    _dragging = true;
    navigator?.didStartUserGesture();
  }

  /// [fraction] is how far the finger moved, as a part of the page width.
  void _dragUpdate(double fraction) {
    controller!.value = (controller!.value - fraction).clamp(0.0, 1.0);
  }

  /// [speed] is the flick speed in page widths per second (+ = right).
  void _dragEnd(double speed) {
    if (!_dragging) return;
    _dragging = false;
    final controller = this.controller!;
    final nav = navigator!;

    final bool stay = speed.abs() >= 1.0 ? speed <= 0 : controller.value > 0.5;
    const curve = Curves.fastLinearToSlowEaseIn;
    if (stay) {
      // Slide the page back in.
      final ms = lerpDouble(800, 0, controller.value)!.floor();
      controller.animateTo(
        1.0,
        duration: Duration(milliseconds: ms.clamp(0, 300)),
        curve: curve,
      );
    } else {
      // Go back. pop() would replay the whole closing animation, so finish
      // it from where the finger left it.
      nav.pop();
      if (controller.isAnimating) {
        final ms = lerpDouble(0, 800, controller.value)!.floor();
        controller.animateBack(
          0.0,
          duration: Duration(milliseconds: ms.clamp(0, 300)),
          curve: curve,
        );
      }
    }

    if (controller.isAnimating) {
      late AnimationStatusListener done;
      done = (_) {
        nav.didStopUserGesture();
        controller.removeStatusListener(done);
      };
      controller.addStatusListener(done);
    } else {
      nav.didStopUserGesture();
    }
  }
}

class _SwipeBackDetector extends StatelessWidget {
  const _SwipeBackDetector({required this.route, required this.child});

  final SwipeBackPageRoute<dynamic> route;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        OneWayDragRecognizer:
            GestureRecognizerFactoryWithHandlers<OneWayDragRecognizer>(
              () => OneWayDragRecognizer(
                // Only claim swipes to the right, and only if going back is
                // allowed right now (not the tab's first page, not mid-animation).
                accepts: (direction) =>
                    direction > 0 && route.popGestureEnabled,
              ),
              (recognizer) {
                double width() => context.size?.width ?? 1;
                recognizer.onStart = (_) => route._dragStart();
                recognizer.onUpdate = (d) {
                  route._dragUpdate((d.primaryDelta ?? 0) / width());
                };
                recognizer.onEnd = (d) {
                  route._dragEnd((d.primaryVelocity ?? 0) / width());
                };
                recognizer.onCancel = () => route._dragEnd(0);
              },
            ),
      },
      child: child,
    );
  }
}

/// A sideways drag that only claims swipes in the direction(s) you allow.
///
/// [accepts] gets +1 for a swipe to the right and -1 for left. If it says
/// no, the swipe is left for other widgets (or a page swipe-back) to take.
class OneWayDragRecognizer extends HorizontalDragGestureRecognizer {
  OneWayDragRecognizer({required this.accepts, super.supportedDevices})
    : super(debugOwner: null) {
    // Don't start a drag that never got far enough to be claimed.
    onlyAcceptDragOnThreshold = true;
  }

  final bool Function(double direction) accepts;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    return super.hasSufficientGlobalDistanceToAccept(
          pointerDeviceKind,
          deviceTouchSlop,
        ) &&
        accepts(globalDistanceMoved.sign);
  }
}
