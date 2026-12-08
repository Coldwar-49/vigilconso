import 'package:flutter/material.dart';

import '../design/design.dart';
import 'home/latest_alert_card.dart';

/// Widget shimmer animé (sans package externe).
/// Affiche un effet de chargement animé aux couleurs du thème.
class ShimmerLoading extends StatefulWidget {
  final Widget child;

  const ShimmerLoading({super.key, required this.child});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        ReduceMotionObserver {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _animation = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void applyMotionSetting() {
    if (reduceMotionOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotionOf(context)) return widget.child;
    final cs = Theme.of(context).colorScheme;
    final baseColor = cs.surfaceContainerHighest;
    final highlightColor = cs.surfaceContainer;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [baseColor, highlightColor, baseColor],
            stops: [
              (_animation.value - 1).clamp(0.0, 1.0),
              _animation.value.clamp(0.0, 1.0),
              (_animation.value + 1).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Boîte shimmer générique — remplace n'importe quel élément pendant le chargement
class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppRadius.sm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Squelette d'une carte de rappel, à la géométrie de `RappelCardLayout`.
/// L'effet porte sur le contenu seul pour laisser voir la structure.
class RappelCardShimmer extends StatelessWidget {
  const RappelCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      margin: EdgeInsets.zero,
      child: ShimmerLoading(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(
                width: kLatestAlertThumbSize, height: kLatestAlertThumbSize),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: double.infinity, height: AppSpacing.md),
                  SizedBox(height: AppSpacing.xs),
                  FractionallySizedBox(
                    widthFactor: 0.6,
                    child: ShimmerBox(
                        width: double.infinity, height: AppSpacing.md),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  ShimmerBox(
                      width: kLatestAlertThumbSize, height: AppSpacing.md),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
