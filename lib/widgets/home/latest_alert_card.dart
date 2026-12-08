import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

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
    final rawTitle =
        (rappel['libelle'] ?? rappel['libelle_produit'])?.toString() ?? '';
    final title = rawTitle.isEmpty ? 'Produit sans nom' : rawTitle;
    final brand =
        (rappel['marque_produit'] ?? rappel['nom_marque'])?.toString() ?? '';
    final date = RappelService.parseDate(
        rappel['date_publication']?.toString() ?? '');
    final isNew = date != null &&
        (now ?? DateTime.now()).difference(date).inDays <= kNewAlertDays;

    return RappelCardLayout(
      imageUrl: ImageUtils.firstImageUrl(rappel['liens_vers_les_images']),
      title: title,
      brand: brand,
      date: date,
      dateExtras: [
        if (isNew)
          const AppBadge(label: 'NOUVEAU', semanticsLabel: 'Nouveau'),
      ],
      semanticLabel: rappelSemanticLabel([
        title,
        brand,
        if (date != null) DateFormat('dd/MM/yyyy').format(date),
        if (isNew) 'nouveau',
      ]),
      margin: EdgeInsets.zero,
      onTap: onTap,
    );
  }
}
