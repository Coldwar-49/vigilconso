// Carte de rappel, partagée par la liste principale et le Fil d'alertes.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/offline_image.dart';

class RappelCard extends StatelessWidget {
  final dynamic rappel;
  final bool isRead;
  final VoidCallback onTap;

  const RappelCard({
    super.key,
    required this.rappel,
    required this.isRead,
    required this.onTap,
  });

  /// Style Google News : pleine largeur, texte à gauche, image à droite.
  @override
  Widget build(BuildContext context) {
    final title =
        rappel['libelle'] ?? rappel['libelle_produit'] ?? 'Produit sans nom';
    final brand =
        (rappel['marque_produit'] ?? rappel['nom_marque'] ?? '').toString();
    final categorie = (rappel['categorie_produit'] ?? '').toString();
    final risque = rappel['risques_encourus']?.toString() ??
        rappel['risque_produit']?.toString();
    final imageUrl = ImageUtils.firstImageUrl(rappel['liens_vers_les_images']);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    DateTime? parsedDate;
    bool isNew = false;
    String timeLabel = '';
    if (rappel['date_publication'] != null) {
      try {
        parsedDate =
            RappelService.parseDate(rappel['date_publication'].toString());
        if (parsedDate != null) {
          timeLabel = _timeAgo(parsedDate);
          isNew = DateTime.now().difference(parsedDate).inDays <= 7;
        }
      } catch (_) {}
    }

    return AppCard(
      onTap: onTap,
      semanticLabel: '$title, $brand, $timeLabel${isRead ? '' : ', non lu'}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Contenu texte (gauche) ──────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badges en haut
                Row(
                  children: [
                    if (!isRead) ...[
                      const AppBadge(label: 'NON LU'),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    if (isNew) ...[
                      const AppBadge(label: 'NOUVEAU'),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    if (categorie.isNotEmpty)
                      Flexible(
                        child: Text(categorie,
                            style: tt.labelSmall?.copyWith(color: cs.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                // Titre principal
                Text(title,
                    style: tt.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: AppSpacing.sm),
                // Marque + date
                Row(
                  children: [
                    if (brand.isNotEmpty) ...[
                      Flexible(
                        child: Text(brand,
                            style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (timeLabel.isNotEmpty)
                        Text('  ·  ',
                            style: tt.bodySmall
                                ?.copyWith(color: cs.outlineVariant)),
                    ],
                    if (timeLabel.isNotEmpty)
                      Text(timeLabel,
                          style: tt.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
                // Badge de risque (icône + texte + couleur centralisée)
                if (risque != null && risque.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  RiskBadge(text: risque),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // ── Image miniature (droite) ────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 90,
              height: 90,
              child: imageUrl != null
                  ? _buildNetworkImageWithFallback(imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx) => _imagePlaceholderSquare(cs))
                  : _imagePlaceholderSquare(cs),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkImageWithFallback(
    String url, {
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext)? errorBuilder,
  }) {
    return OfflineImage(
      url,
      fit: fit,
      errorBuilder: (context) {
        if (errorBuilder != null) return errorBuilder(context);
        final cs = Theme.of(context).colorScheme;
        return Container(
          color: cs.surfaceContainerHighest,
          child: Center(
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.image_not_supported_outlined,
                  size: 22, color: cs.onSurfaceVariant),
              const SizedBox(height: AppSpacing.xxs),
              Text('Image indisponible',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: cs.onSurfaceVariant)),
            ]),
          ),
        );
      },
    );
  }

  /// Retourne "il y a X jours/heures/minutes" ou la date formatée
  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Widget _imagePlaceholderSquare(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.warning_amber_rounded,
            size: 32, color: cs.onSurfaceVariant.withValues(alpha: 0.5)),
      ),
    );
  }
}
