/// Mise en forme à l'affichage des valeurs reçues de l'API RappelConso.
library;

import 'package:intl/intl.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/constants.dart';

/// Libellé accentué d'une valeur `categorie_produit` ; à défaut, la valeur
/// reçue avec une majuscule initiale.
String categoryLabel(String raw) {
  final value = raw.toLowerCase();
  for (final entry in AppConstants.categoryApiValues.entries) {
    if (entry.value == value) return AppConstants.categories[entry.key]!;
  }
  return raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
}

/// Date au format `dd/MM/yyyy` ; la valeur brute si elle est illisible.
String? formatDisplayDate(Object? raw) {
  if (raw == null) return null;
  final text = raw.toString();
  final date = RappelService.parseDate(text);
  return date == null ? text : DateFormat('dd/MM/yyyy').format(date);
}
