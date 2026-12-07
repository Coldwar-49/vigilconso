import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/app_menu.dart';

/// Largeur maximale du contenu de l'accueil sur écran large.
const double kHomeMaxContentWidth = 640;

// Métriques de titleLarge, bodyMedium et bodyLarge (contrat typographique).
const double _kTitleSize = 22;
const double _kTitleHeight = 1.27;
const double _kSloganSize = 14;
const double _kSloganHeight = 1.43;
const double _kInputSize = 16;
const double _kInputHeight = 1.5;

/// Hauteurs de l'en-tête (UI-SPEC § 1) : 140 déplié / 64 replié à 100 %,
/// hors barre d'état.
class HomeHeaderMetrics {
  const HomeHeaderMetrics({
    required this.topPadding,
    required this.titleBlock,
    required this.sloganBlock,
    required this.searchBlock,
  });

  factory HomeHeaderMetrics.compute({
    required TextScaler textScaler,
    required double topPadding,
  }) {
    final titleBlock = math.max(kMinTouch,
        textScaler.scale(_kTitleSize) * _kTitleHeight + AppSpacing.sm);
    final sloganBlock = textScaler.scale(_kSloganSize) * _kSloganHeight;
    final field = math.max(kMinTouch,
        textScaler.scale(_kInputSize) * _kInputHeight + AppSpacing.xl);
    return HomeHeaderMetrics(
      topPadding: topPadding,
      titleBlock: titleBlock,
      sloganBlock: sloganBlock,
      searchBlock: field + 2 * AppSpacing.sm,
    );
  }

  static const double kMinTouch = AppSpacing.xxxl;

  final double topPadding;
  final double titleBlock;
  final double sloganBlock;
  final double searchBlock;

  double get collapsed => topPadding + searchBlock;
  double get expanded =>
      topPadding + titleBlock + sloganBlock + AppSpacing.sm + searchBlock;
}

/// En-tête repliable de l'accueil : titre, menu et slogan s'effacent au
/// défilement, la barre de recherche (avec le scan) reste épinglée.
class HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  HomeHeaderDelegate({
    required this.metrics,
    required this.searchController,
    required this.onSubmitted,
    required this.onScan,
    this.searchFocusNode,
  });

  final HomeHeaderMetrics metrics;
  final TextEditingController searchController;
  final FocusNode? searchFocusNode;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onScan;

  @override
  double get minExtent => metrics.collapsed;

  @override
  double get maxExtent => metrics.expanded;

  @override
  bool shouldRebuild(covariant HomeHeaderDelegate oldDelegate) =>
      oldDelegate.metrics.expanded != metrics.expanded ||
      oldDelegate.metrics.collapsed != metrics.collapsed ||
      oldDelegate.searchController != searchController ||
      oldDelegate.searchFocusNode != searchFocusNode ||
      oldDelegate.onSubmitted != onSubmitted ||
      oldDelegate.onScan != onScan;

  // La structure de l'arbre ne doit pas dépendre de shrinkOffset : le champ
  // perdrait le focus pendant le défilement.
  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tt = theme.textTheme;
    final range = maxExtent - minExtent;
    final t = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final faded = t > 0.5;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Le dégradé du thème sombre est pâle : icônes d'état sombres.
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cs.primary, cs.secondary],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Découpé sous la barre d'état : le titre glisse sans la
            // recouvrir.
            Positioned(
              top: metrics.topPadding,
              left: 0,
              right: 0,
              height:
                  metrics.titleBlock + metrics.sloganBlock + AppSpacing.sm,
              child: ClipRect(
                child: Transform.translate(
                  offset: Offset(0, -shrinkOffset),
                  child: IgnorePointer(
                    ignoring: faded,
                    child: ExcludeSemantics(
                      excluding: faded,
                      child: Opacity(
                        opacity: 1 - t,
                        child: _buildTitle(cs, tt),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: metrics.searchBlock,
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: kHomeMaxContentWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                    child: _buildSearchField(cs, tt),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(ColorScheme cs, TextTheme tt) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: metrics.titleBlock,
            child: Row(
              children: [
                Icon(Icons.shield, color: cs.onPrimary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'VigilConso',
                    style: tt.titleLarge?.copyWith(color: cs.onPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppMenu(iconColor: cs.onPrimary),
              ],
            ),
          ),
          Text(
            'Vos achats surveillés, votre famille protégée',
            style: tt.bodyMedium
                ?.copyWith(color: cs.onPrimary.withValues(alpha: 0.9)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(ColorScheme cs, TextTheme tt) {
    return TextField(
      key: const Key('home-search-field'),
      controller: searchController,
      focusNode: searchFocusNode,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: tt.bodyLarge,
      decoration: InputDecoration(
        hintText: 'Produit ou marque...',
        hintStyle: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        prefixIcon: ExcludeSemantics(
          child: Icon(Icons.search, color: cs.onSurfaceVariant),
        ),
        suffixIcon: IconButton(
          icon: Icon(Icons.qr_code_scanner, color: cs.primary),
          tooltip: 'Scanner un code-barres',
          constraints: const BoxConstraints(
              minWidth: AppSpacing.xxxl, minHeight: AppSpacing.xxxl),
          onPressed: onScan,
        ),
        filled: true,
        fillColor: cs.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
