import 'package:flutter/material.dart';

import '../services/scan_lookup_service.dart';

/// Affiche le résultat d'une vérification de code-barres, piloté par
/// [ScanOutcome] (jamais par analyse de texte).
class ScanResultView extends StatelessWidget {
  const ScanResultView({super.key, required this.result});

  final ScanLookupResult result;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    switch (result.outcome) {
      case ScanOutcome.recalled:
        color = Colors.red;
        icon = Icons.warning_amber_rounded;
      case ScanOutcome.clear:
        color = Colors.green;
        icon = Icons.check_circle_outline;
      case ScanOutcome.incomplete:
        color = Colors.grey;
        icon = Icons.cloud_off;
      case ScanOutcome.invalid:
        color = Colors.grey;
        icon = Icons.qr_code_2;
      case ScanOutcome.error:
        color = Colors.grey;
        icon = Icons.error_outline;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          ..._content(color),
        ],
      ),
    );
  }

  List<Widget> _content(Color color) {
    const body = TextStyle(fontSize: 16, height: 1.5);
    switch (result.outcome) {
      case ScanOutcome.incomplete:
        return const [
          Text('Vérification incomplète hors ligne',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text(
              'Les rappels de plus de 30 jours ne sont pas disponibles sans connexion. Reconnectez-vous pour une vérification complète.',
              style: body),
        ];
      case ScanOutcome.invalid:
        return const [
          Text(
              'Ce code ne correspond pas à un code-barres produit (EAN). Vérification impossible.',
              style: body),
        ];
      case ScanOutcome.error:
        return const [
          Text('Vérification impossible pour le moment. Réessayez.',
              style: body),
        ];
      case ScanOutcome.clear:
        return [
          Text(
              '✅ Aucun rappel trouvé pour ce produit (code-barres: ${result.gtin})',
              style: body),
        ];
      case ScanOutcome.recalled:
        final widgets = <Widget>[
          Text('⚠️ ATTENTION: Produit rappelé!',
              style: body.copyWith(
                  color: color, fontWeight: FontWeight.bold)),
          Text('Code-barres: ${result.gtin}', style: body),
        ];
        if (result.fromLocal) {
          widgets.add(Text('(données hors ligne)',
              style: body.copyWith(fontStyle: FontStyle.italic)));
        }
        for (var i = 0; i < result.recalls.length; i++) {
          final item = result.recalls[i];
          final url = item['lien_vers_la_fiche_rappel']?.toString() ?? '';
          widgets.add(const SizedBox(height: 12));
          widgets.add(Text(
            '--- Rappel ${i + 1} ---\n'
            'Produit: ${item['libelle'] ?? item['modeles_ou_references'] ?? 'Non spécifié'}\n'
            'Marque: ${item['marque_produit'] ?? 'Non spécifiée'}\n'
            'Raison: ${item['motif_rappel'] ?? 'Non spécifiée'}\n'
            'Date: ${item['date_publication'] ?? 'Non spécifiée'}'
            '${url.isNotEmpty ? '\nPlus d\'infos: $url' : ''}',
            style: body.copyWith(color: color),
          ));
        }
        if (result.totalCount > 5) {
          widgets.add(const SizedBox(height: 12));
          widgets.add(Text('NB: ${result.totalCount - 5} autres rappels trouvés.',
              style: body));
        }
        return widgets;
    }
  }
}
