// Carte de rappel, partagée par la liste principale et le Fil d'alertes.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/image_utils.dart';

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
    final imageUrl = _extractFirstImageUrl(rappel);
    final cs = Theme.of(context).colorScheme;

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

    final riskColor = _riskColor(risque, cs);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.hardEdge,
      child: Semantics(
        label: '$title, $brand, $timeLabel${isRead ? '' : ', non lu'}',
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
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
                          if (!isRead)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('NON LU',
                                  style: TextStyle(
                                      color: cs.onPrimary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5)),
                            ),
                          if (isNew)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('NOUVEAU',
                                  style: TextStyle(
                                      color: cs.onPrimary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5)),
                            ),
                          if (categorie.isNotEmpty)
                            Flexible(
                              child: Text(categorie,
                                  style: TextStyle(
                                      color: cs.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Titre principal
                      Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              height: 1.35),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      // Marque + date
                      Row(
                        children: [
                          if (brand.isNotEmpty) ...[
                            Flexible(
                              child: Text(brand,
                                  style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            if (timeLabel.isNotEmpty)
                              Text('  ·  ',
                                  style: TextStyle(
                                      color: cs.outlineVariant, fontSize: 12)),
                          ],
                          if (timeLabel.isNotEmpty)
                            Text(timeLabel,
                                style: TextStyle(
                                    color: cs.onSurfaceVariant, fontSize: 12)),
                        ],
                      ),
                      // Puce de risque
                      if (risque != null && risque.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(right: 5),
                              decoration: BoxDecoration(
                                  color: riskColor, shape: BoxShape.circle),
                            ),
                            Flexible(
                              child: Text(risque,
                                  style: TextStyle(
                                      color: riskColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // ── Image miniature (droite) ────────────────────────
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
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
          ),
        ),
      ), // closes Semantics
    );
  }

  /// Extrait la première URL valide depuis liens_vers_les_images (String ou List)
  String? _extractFirstImageUrl(dynamic rappel) {
    final dynamic imagesData = rappel['liens_vers_les_images'];
    if (imagesData == null) return null;

    if (imagesData is String && imagesData.isNotEmpty) {
      final rawUrls = imagesData.split(RegExp(r'[,;|\s]+'));
      for (var url in rawUrls) {
        final trimmed = url.trim().replaceAll('"', '').replaceAll("'", "");
        if (trimmed.startsWith('http')) return trimmed;
      }
    } else if (imagesData is List) {
      for (final item in imagesData) {
        if (item is String && item.trim().startsWith('http')) {
          return item.trim();
        }
      }
    }
    return null;
  }

  Widget _buildNetworkImageWithFallback(
    String url, {
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext)? errorBuilder,
  }) {
    final imageUrl = ImageUtils.proxiedUrl(url);
    return Image.network(
      imageUrl,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        if (errorBuilder != null) return errorBuilder(context);
        final cs = Theme.of(context).colorScheme;
        return Container(
          color: cs.surfaceContainerHighest,
          child: Center(
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.image_not_supported_outlined,
                  size: 22, color: cs.onSurfaceVariant),
              const SizedBox(height: 2),
              Text('Image indisponible',
                  style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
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

  /// Couleur selon le niveau de risque
  Color _riskColor(String? risque, ColorScheme cs) {
    if (risque == null) return cs.surfaceContainerHighest;
    final r = risque.toLowerCase();
    if (r.contains('grave') ||
        r.contains('sérieux') ||
        r.contains('serieux') ||
        r.contains('élevé')) {
      return const Color(0xFFB71C1C);
    }
    if (r.contains('modéré') || r.contains('moyen')) {
      return const Color(0xFFE65100);
    }
    if (r.contains('faible') || r.contains('bénin') || r.contains('benin')) {
      return const Color(0xFF1B5E20);
    }
    return cs.primary;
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
