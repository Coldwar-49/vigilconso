import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// RefreshIndicator qui répond aussi au glisser à la souris (desktop, web).
class PullToRefresh extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const PullToRefresh(
      {super.key, required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: RefreshIndicator(onRefresh: onRefresh, child: child),
    );
  }
}
