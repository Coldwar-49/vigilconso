import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service de gestion du statut lu/non-lu des rappels.
/// Stocke les IDs des rappels lus dans SharedPreferences (clé 'read_rappels').
/// ID : numero_fiche, à défaut reference_fiche puis libelle.
class ReadStatusService {
  static const String _readKey = 'read_rappels';

  /// Incrémenté à chaque nouvel id marqué lu : permet aux providers de recalculer les compteurs.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Identifiant de lecture d'un rappel, seule définition pour tous les
  /// lecteurs et écrivains. numero_fiche est propre à chaque fiche, au contraire
  /// du libellé ; les replis ne servent que s'il est absent ou vide.
  /// Distinct de la clé des favoris (FavoritesService.favoriteKey).
  static String getRappelId(dynamic rappel) {
    for (final key in const ['numero_fiche', 'reference_fiche', 'libelle']) {
      final value = rappel[key]?.toString() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  /// Loads all read IDs from SharedPreferences.
  static Future<Set<String>> getReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_readKey) ?? [];
    return Set<String>.from(raw);
  }

  /// Marks a rappel as read. Idempotent — avoids unnecessary writes.
  static Future<void> markAsRead(String id) async {
    if (id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_readKey) ?? [];
    final readSet = Set<String>.from(raw);
    if (readSet.contains(id)) return;
    readSet.add(id);
    await prefs.setStringList(_readKey, readSet.toList());
    revision.value++;
  }

  /// Returns true if the rappel with this ID has been read.
  static Future<bool> isRead(String id) async {
    if (id.isEmpty) return false;
    final readSet = await getReadIds();
    return readSet.contains(id);
  }

  /// Returns the count of unread rappels in a list.
  static Future<int> getUnreadCount(List<dynamic> rappels) async {
    if (rappels.isEmpty) return 0;
    final readSet = await getReadIds();
    int unread = 0;
    for (final r in rappels) {
      final id = getRappelId(r);
      if (id.isNotEmpty && !readSet.contains(id)) unread++;
    }
    return unread;
  }
}
