// Carte de rappel partagée : listes, recherche, Fil, suivi et accueil.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/display_labels.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/utils/rappel_values.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/offline_image.dart';

/// Géométrie commune des cartes de rappel (D-01) : vignette à gauche, colonne
/// de texte, action facultative à droite. La hauteur suit le texte.
class RappelCardLayout extends StatelessWidget {
  const RappelCardLayout({
    super.key,
    required this.imageUrl,
    required this.title,
    this.brand = '',
    this.date,
    this.topBadges = const [],
    this.dateExtras = const [],
    this.riskText,
    this.trailing,
    required this.onTap,
    this.semanticLabel,
    this.margin,
  });

  final String? imageUrl;
  final String title;
  final String brand;
  final DateTime? date;

  /// Ligne au-dessus du titre.
  final List<Widget> topBadges;

  /// Éléments placés à côté de la date.
  final List<Widget> dateExtras;
  final String? riskText;

  /// Action à droite, dans un carré de 48.
  final Widget? trailing;
  final VoidCallback onTap;

  /// S'il est fourni, il remplace la lecture de la colonne de texte : il doit
  /// donc tout dire, danger compris.
  final String? semanticLabel;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final url = imageUrl;
    final published = date;
    final risk = riskText;
    final large = largeTextOf(context);
    final badge =
        risk == null || risk.isEmpty ? null : RiskBadge(text: risk);

    final row = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: kLatestAlertThumbSize,
              height: kLatestAlertThumbSize,
              child: url != null
                  ? OfflineImage(url,
                      fit: BoxFit.cover,
                      semanticLabel: 'Photo du produit',
                      errorBuilder: _placeholder)
                  : _placeholder(context),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ExcludeSemantics(
              excluding: semanticLabel != null,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (topBadges.isNotEmpty) ...[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: topBadges,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(title,
                    style: tt.titleSmall,
                    // Texte très agrandi : 2 lignes ne montrent que 2 mots.
                    maxLines: large ? 4 : 2,
                    overflow: TextOverflow.ellipsis),
                if (brand.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(brand,
                      style:
                          tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: large ? null : 1,
                      overflow: large ? null : TextOverflow.ellipsis),
                ],
                if (published != null || dateExtras.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (published != null)
                        Text(DateFormat('dd/MM/yyyy').format(published),
                            style: tt.bodySmall),
                      ...dateExtras,
                    ],
                  ),
                ],
                if (badge != null && !large) ...[
                  const SizedBox(height: AppSpacing.sm),
                  badge,
                ],
              ],
            ),
            ),
          ),
          if (trailing != null)
            SizedBox.square(
              dimension: AppSpacing.xxxl,
              child: Center(child: trailing),
            ),
        ],
      );

    return AppCard(
      margin: margin,
      onTap: onTap,
      semanticLabel: semanticLabel,
      // Texte très agrandi : le danger prend toute la largeur de la carte,
      // sinon les mots longs sont coupés.
      child: badge == null || !large
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row,
                const SizedBox(height: AppSpacing.sm),
                ExcludeSemantics(
                  excluding: semanticLabel != null,
                  child: badge,
                ),
              ],
            ),
    );
  }

  /// Icône seule : aucun texte, qui déborderait de la vignette.
  Widget _placeholder(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.image_not_supported_outlined,
            color: cs.onSurfaceVariant, semanticLabel: 'Image indisponible'),
      ),
    );
  }
}

/// Libellé lu d'une carte : parties vides omises.
String rappelSemanticLabel(List<String> parts) =>
    parts.where((part) => part.trim().isNotEmpty).join(', ');

/// Carte d'un rappel dans les listes. L'écart entre cartes vient de la liste.
class RappelCard extends StatelessWidget {
  final dynamic rappel;
  final bool isRead;
  final VoidCallback onTap;

  /// Action à droite (cœur des favoris).
  final Widget? trailing;

  /// Date de référence, injectable pour les tests.
  final DateTime? now;

  const RappelCard({
    super.key,
    required this.rappel,
    required this.isRead,
    required this.onTap,
    this.trailing,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rawTitle =
        (rappel['libelle'] ?? rappel['libelle_produit'])?.toString() ?? '';
    final title = rawTitle.isEmpty ? 'Produit sans nom' : rawTitle;
    final brand =
        (rappel['marque_produit'] ?? rappel['nom_marque'])?.toString() ?? '';
    final category = rappel['categorie_produit']?.toString() ?? '';
    final risk = splitRappelValues(
            rappel['risques_encourus'] ?? rappel['risque_produit'])
        .join(' · ');
    final date = RappelService.parseDate(
        rappel['date_publication']?.toString() ?? '');
    final dateLabel =
        date == null ? '' : DateFormat('dd/MM/yyyy').format(date);
    final isNew = date != null &&
        (now ?? DateTime.now()).difference(date).inDays <= kNewAlertDays;

    return RappelCardLayout(
      imageUrl: ImageUtils.firstImageUrl(rappel['liens_vers_les_images']),
      title: title,
      brand: brand,
      date: date,
      topBadges: [
        if (!isRead)
          const AppBadge(label: 'NON LU', semanticsLabel: 'Non lu'),
        if (isNew)
          const AppBadge(label: 'NOUVEAU', semanticsLabel: 'Nouveau'),
        if (category.isNotEmpty)
          Text(categoryLabel(category),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              maxLines: largeTextOf(context) ? null : 1,
              overflow:
                  largeTextOf(context) ? null : TextOverflow.ellipsis),
      ],
      riskText: risk,
      trailing: trailing,
      onTap: onTap,
      semanticLabel: rappelSemanticLabel([
        title,
        brand,
        dateLabel,
        categoryLabel(category),
        if (risk.isNotEmpty) 'danger : $risk',
        if (isNew) 'nouveau',
        if (!isRead) 'non lu',
      ]),
      margin: EdgeInsets.zero,
    );
  }
}
