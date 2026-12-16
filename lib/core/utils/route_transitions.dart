import 'package:flutter/material.dart';

/// Shared subtle slide + fade transition used across Shop Mate screens.
Route<T> buildSlideFadeRoute<T>(
  Widget page, {
  Duration transitionDuration = const Duration(milliseconds: 240),
  Duration reverseTransitionDuration = const Duration(milliseconds: 200),
  double beginOffsetX = 0.08,
}) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset(beginOffsetX, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}
