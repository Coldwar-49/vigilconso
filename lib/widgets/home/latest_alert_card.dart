import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/offline_image.dart';

/// Côté de la vignette d'une dernière alerte (UI-SPEC § 4).
const double kLatestAlertThumbSize = 80;

/// Nombre de jours pendant lesquels une alerte est signalée comme nouvelle.
const int kNewAlertDays = 7;

/// Carte horizontale d'une dernière alerte : vignette à gauche, titre, marque
/// et date à droite. Sa hauteur suit le texte.
class LatestAlertCard extends StatelessWidget {
  const LatestAlertCard({
    super.key,
    required this.rappel,
    required this.onTap,
    this.now,
  });

  /// Rappel déjà normalisé par `Rappel.fromJson(m).toJson()`.
  final Map<String, dynamic> rappel;
  final VoidCallback onTap;

  /// Date de référence, injectable pour les tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rawTitle =
        (rappel['libelle'] ?? rappel['libelle_produit'])?.toString() ?? '';
    final title = rawTitle.isEmpty ? 'Produit sans nom' : rawTitle;
    final brand =
        (rappel['marque_produit'] ?? rappel['nom_marque'])?.toString() ?? '';
    final date = RappelService.parseDate(
        rappel['date_publication']?.toString() ?? '');
    final isNew = date != null &&
        (now ?? DateTime.now()).difference(date).inDays <= kNewAlertDays;
    final imageUrl = ImageUtils.firstImageUrl(rappel['liens_vers_les_images']);

    return AppCard(
      margin: EdgeInsets.zero,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: kLatestAlertThumbSize,
              height: kLatestAlertThumbSize,
              child: imageUrl != null
                  ? OfflineImage(imageUrl,
                      fit: BoxFit.cover, errorBuilder: _placeholder)
                  : _placeholder(context),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: tt.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                if (brand.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(brand,
                      style:
                          tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (date != null)
                      Text(DateFormat('dd/MM/yyyy').format(date),
                          style: tt.bodySmall),
                    if (isNew) const AppBadge(label: 'NOUVEAU'),
                  ],
                ),
              ],
            ),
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
