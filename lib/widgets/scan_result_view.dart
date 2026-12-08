import 'package:flutter/material.dart';

import '../design/design.dart';
import '../services/scan_lookup_service.dart';
import '../utils/display_labels.dart';

/// Affiche le résultat d'une vérification de code-barres, piloté par
/// [ScanOutcome] (jamais par analyse de texte).
class ScanResultView extends StatelessWidget {
  const ScanResultView({super.key, required this.result});

  final ScanLookupResult result;

  @override
  Widget build(BuildContext context) {
    final rc = context.riskColors;
    final cs = Theme.of(context).colorScheme;
    final Color color;
    final IconData icon;
    switch (result.outcome) {
      case ScanOutcome.recalled:
        color = rc.grave;
        icon = Icons.warning_amber_rounded;
      case ScanOutcome.clear:
        color = rc.faible;
        icon = Icons.check_circle_outline;
      case ScanOutcome.incomplete:
        color = cs.onSurfaceVariant;
        icon = Icons.cloud_off;
      case ScanOutcome.invalid:
        color = cs.onSurfaceVariant;
        icon = Icons.qr_code_2;
      case ScanOutcome.error:
        color = cs.onSurfaceVariant;
        icon = Icons.error_outline;
    }

    // Le résultat apparaît après le scan : il est annoncé.
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        width: double.infinity,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: AppSpacing.sm),
            ..._content(context, color),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, Color color) {
    final tt = Theme.of(context).textTheme;
    final body = tt.bodyLarge;
    switch (result.outcome) {
      case ScanOutcome.incomplete:
        return [
          Text('Vérification incomplète hors ligne', style: tt.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
              'Les rappels de plus de 30 jours ne sont pas disponibles sans connexion. Reconnectez-vous pour une vérification complète.',
              style: body),
        ];
      case ScanOutcome.invalid:
        return [
          Text(
              'Ce code ne correspond pas à un code-barres produit (EAN). Vérification impossible.',
              style: body),
        ];
      case ScanOutcome.error:
        return [
          Text('Vérification impossible pour le moment. Réessayez.',
              style: body),
        ];
      case ScanOutcome.clear:
        return [
          Text(
              'Aucun rappel trouvé pour ce produit (code-barres : ${result.gtin})',
              style: body),
        ];
      case ScanOutcome.recalled:
        // Seuls les rappels absents de la liste sont « autres ».
        final others = result.totalCount - result.recalls.length;
        return [
          Text('ATTENTION : produit rappelé !',
              style: tt.titleMedium?.copyWith(color: color)),
          Text('Code-barres : ${result.gtin}', style: body),
          if (result.fromLocal)
            Text('(données hors ligne)',
                style: tt.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          for (final item in result.recalls)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: _recallCard(context, item),
            ),
          if (others > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
                others == 1
                    ? '1 autre rappel trouvé.'
                    : '$others autres rappels trouvés.',
                style: tt.bodyMedium),
          ],
        ];
    }
  }

  /// Texte en couleur normale : seuls l'en-tête, l'icône et la bordure du
  /// résultat portent le rouge.
  Widget _recallCard(BuildContext context, Map<String, dynamic> item) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final detail = tt.bodyMedium?.copyWith(color: cs.onSurface);
    final url = item['lien_vers_la_fiche_rappel']?.toString() ?? '';
    return AppCard(
      margin: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                '${item['libelle'] ?? item['modeles_ou_references'] ?? 'Non spécifié'}',
                style: tt.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text('Marque : ${item['marque_produit'] ?? 'Non spécifiée'}',
                style: detail),
            Text('Raison : ${item['motif_rappel'] ?? 'Non spécifiée'}',
                style: detail),
            Text(
                'Date : ${formatDisplayDate(item['date_publication']) ?? 'Non spécifiée'}',
                style: detail),
            if (url.isNotEmpty)
              SelectableText(url,
                  style: tt.bodySmall?.copyWith(color: cs.primary)),
          ],
        ),
      ),
    );
  }
}
