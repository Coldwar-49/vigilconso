import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:synchronized/synchronized.dart';

class FavoritesService {
  static const String _key = 'favorites';
  static final _lock = Lock(); // Sérialise toutes les écritures — non-réentrant (Pitfall 6)

  /// Clé canonique d'un favori (D-17 / B3) : id (non nul, non 0, non vide),
  /// sinon lien_vers_la_fiche_rappel, sinon libelle, sinon ''.
  static String favoriteKey(Map<String, dynamic> rappel) {
    final id = rappel['id']?.toString();
    if (id != null && id.isNotEmpty && id != '0') return id;
    final lien = rappel['lien_vers_la_fiche_rappel']?.toString();
    if (lien != null && lien.isNotEmpty) return lien;
    final libelle = rappel['libelle']?.toString();
    if (libelle != null && libelle.isNotEmpty) return libelle;
    return '';
  }

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final List decoded = jsonDecode(raw);
    return decoded.cast<Map<String, dynamic>>();
  }

  static Future<bool> isFavorite(String id) async {
    final favorites = await getFavorites();
    return favorites.any((f) => favoriteKey(f) == id);
  }

  static Future<void> toggleFavorite(Map<String, dynamic> rappel) async {
    await _lock.synchronized(() async {
      final id = favoriteKey(rappel);
      final already = await _isFavoriteUnlocked(id);
      if (already) {
        await _removeFavoriteUnlocked(id);
      } else {
        await _addFavoriteUnlocked(rappel);
      }
    });
  }

  static Future<void> addFavorite(Map<String, dynamic> rappel) async {
    await _lock.synchronized(() async {
      await _addFavoriteUnlocked(rappel);
    });
  }

  static Future<void> removeFavorite(String id) async {
    await _lock.synchronized(() async {
      await _removeFavoriteUnlocked(id);
    });
  }

  static bool _isEmptyValue(dynamic v) =>
      v == null ||
      (v is String && v.trim().isEmpty) ||
      (v is List && v.isEmpty) ||
      (v is Map && v.isEmpty);

  /// Complète des favoris existants avec des enregistrements frais (D-02).
  /// Ne remplace que les entrées dont la clé correspond, au même rang ; une
  /// valeur fraîche nulle/vide n'écrase jamais une valeur stockée. Retourne le
  /// nombre d'entrées remplacées ; 0 sans écriture en cas d'abandon.
  static Future<int> mergeEnriched(
      Map<String, Map<String, dynamic>> freshByKey) async {
    if (freshByKey.isEmpty) return 0;
    return _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return 0;
      final List<dynamic> stored = jsonDecode(raw) as List<dynamic>;
      var replaced = 0;
      final merged = <dynamic>[];
      for (final f in stored) {
        final entry = Map<String, dynamic>.from(f as Map);
        final fresh = freshByKey[favoriteKey(entry)];
        if (fresh == null) {
          merged.add(f);
          continue;
        }
        final cleaned = <String, dynamic>{
          for (final e in fresh.entries)
            if (!_isEmptyValue(e.value)) e.key: e.value,
        };
        merged.add({...entry, ...cleaned});
        replaced++;
      }
      if (merged.length != stored.length) {
        debugPrint('mergeEnriched: longueur modifiée, abandon');
        return 0;
      }
      if (replaced == 0) return 0;
      await prefs.setString(_key, jsonEncode(merged));
      return replaced;
    });
  }

  // ── Helpers privés non verrouillés ────────────────────────────────────────
  // Appelés UNIQUEMENT depuis l'intérieur d'un bloc _lock.synchronized.
  // NE PAS appeler _lock.synchronized() ici (Lock non-réentrant — Pitfall 6).

  static Future<bool> _isFavoriteUnlocked(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? '[]';
    final List<dynamic> favorites = jsonDecode(raw) as List<dynamic>;
    return favorites
        .any((f) => favoriteKey(Map<String, dynamic>.from(f as Map)) == id);
  }

  static Future<void> _addFavoriteUnlocked(Map<String, dynamic> rappel) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? '[]';
    final List<dynamic> favorites = jsonDecode(raw) as List<dynamic>;
    final id = favoriteKey(rappel);
    // Éviter les doublons
    final exists = favorites
        .any((f) => favoriteKey(Map<String, dynamic>.from(f as Map)) == id);
    if (!exists) {
      favorites.add(rappel);
      await prefs.setString(_key, jsonEncode(favorites));
    }
  }

  static Future<void> _removeFavoriteUnlocked(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? '[]';
    final List<dynamic> favorites = jsonDecode(raw) as List<dynamic>;
    favorites.removeWhere(
        (f) => favoriteKey(Map<String, dynamic>.from(f as Map)) == id);
    await prefs.setString(_key, jsonEncode(favorites));
  }
}
