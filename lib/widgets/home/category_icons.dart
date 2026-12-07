import 'package:flutter/material.dart';

/// Icônes des catégories, alignées sur les noms de `AppConstants.categoryIcons`.
const Map<String, IconData> _categoryIcons = {
  'all': Icons.list_alt,
  'alimentation': Icons.fastfood,
  'automobile': Icons.directions_car,
  'bebe_enfant': Icons.child_care,
  'hygiene_beaute': Icons.spa,
  'vetement_mode': Icons.checkroom,
  'sport_loisirs': Icons.sports_soccer,
  'maison_habitat': Icons.home,
  'appareils_outils': Icons.electrical_services,
  'equipements_communication': Icons.devices,
  'autres': Icons.more_horiz,
};

/// Icône de la catégorie [key], ou une icône générique si la clé est inconnue.
IconData categoryIconFor(String key) =>
    _categoryIcons[key] ?? Icons.category_outlined;
