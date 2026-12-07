import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/utils/constants.dart';

/// Service centralisé pour récupérer les rappels depuis l'API gouvernementale.
/// Gère également un cache local pour affichage hors-ligne.
///
/// CONTRAINTES API :
/// - Le paramètre `sort` est IGNORÉ : utiliser `order_by`, sans quoi les
///   enregistrements renvoyés dans la limite ne sont pas les plus récents.
/// - `offset + limit` ne peut pas dépasser 10 000 → on ne peut pas aller chercher
///   les derniers enregistrements avec offset = total - limit (total > 10 000).
/// SOLUTION : filtre `where=date_publication >= "YYYY-01-01"` pour ne récupérer
/// que des données récentes, puis tri local.
class RappelService {
  static const String _cacheKey = 'cached_rappels_v4_';
  static const String _lastFetchKey = 'last_fetch_v4_';

  /// Récupère les rappels pour une catégorie donnée.
  /// [forceRefresh] : force un appel API même si le cache est récent.
  /// [dateFrom] / [dateTo] : filtres optionnels au format 'YYYY-MM-DD'.
  static Future<Map<String, dynamic>> fetchRappels({
    required String categoryKey,
    String searchQuery = '',
    String? dateFrom,
    String? dateTo,
    int limit = 100,
    bool newestFirst = true,
    bool forceRefresh = false,
    LocalRappelStore? local,
  }) async {
    // Liste simple (sans recherche ni filtre de date) : seule celle-ci
    // utilise le cache SharedPreferences (B1, Point 5).
    final plain = searchQuery.isEmpty && dateFrom == null && dateTo == null;
    final cacheKey = '$_cacheKey$categoryKey';
    final lastFetchKey = '$_lastFetchKey$categoryKey';

    // Vérifier si le cache est encore valide (moins de 5 min)
    if (!forceRefresh && plain) {
      final cached = await _getCached(cacheKey, lastFetchKey);
      if (cached != null) {
        return {'results': cached, 'fromCache': true};
      }
    }

    try {
      final year = DateTime.now().year - 1;
      final List<String> filters = [];

      // Filtre date pour limiter aux données récentes
      if (searchQuery.isEmpty) {
        filters.add('date_publication >= "$year-01-01"');
      }

      final categoryFilter = AppConstants.getCategoryFilter(categoryKey);
      if (categoryFilter.isNotEmpty) {
        filters.add('($categoryFilter)');
      }

      if (searchQuery.isNotEmpty) {
        final query = searchQuery.replaceAll('"', '');
        filters.add(
          '(libelle like "%$query%" or modeles_ou_references like "%$query%" '
          'or marque_produit like "%$query%")',
        );
      }

      // Filtres de date optionnels (s'ajoutent aux filtres existants)
      if (dateFrom != null) {
        filters.add('date_publication >= "$dateFrom"');
      }
      if (dateTo != null) {
        filters.add('date_publication <= "$dateTo"');
      }

      // order_by choisit quels enregistrements entrent dans la limite.
      final order = newestFirst ? 'desc' : 'asc';
      String apiUrl = '${AppConstants.apiBaseUrl}/records?limit=$limit'
          '&order_by=date_publication%20$order';
      if (filters.isNotEmpty) {
        apiUrl += '&where=${Uri.encodeQueryComponent(filters.join(" AND "))}';
      }

      final response =
          await http.get(Uri.parse(apiUrl)).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final results = List<dynamic>.from(data['results'] ?? []);

        // Tri local, pour les dates au format hétérogène
        results.sort((a, b) {
          final dateA = parseDate(a['date_publication'] ?? '');
          final dateB = parseDate(b['date_publication'] ?? '');
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          return newestFirst ? dateB.compareTo(dateA) : dateA.compareTo(dateB);
        });

        // Mettre en cache uniquement les listes simples
        if (plain) {
          await _saveCache(cacheKey, lastFetchKey, results);
        }

        return {'results': results, 'fromCache': false};
      } else {
        return await _fallback(
          plain: plain,
          local: local,
          categoryKey: categoryKey,
          searchQuery: searchQuery,
          dateFrom: dateFrom,
          dateTo: dateTo,
          newestFirst: newestFirst,
          cacheKey: cacheKey,
          error: 'Erreur API: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('RappelService error: $e');
      return _fallback(
        plain: plain,
        local: local,
        categoryKey: categoryKey,
        searchQuery: searchQuery,
        dateFrom: dateFrom,
        dateTo: dateTo,
        newestFirst: newestFirst,
        cacheKey: cacheKey,
        error: 'Erreur réseau: $e',
      );
    }
  }

  /// Ordre de repli (D-18, Point 6) : instantané local drift, puis ancien
  /// cache SharedPreferences (liste simple uniquement), puis erreur.
  static Future<Map<String, dynamic>> _fallback({
    required bool plain,
    required LocalRappelStore? local,
    required String categoryKey,
    required String searchQuery,
    required String? dateFrom,
    required String? dateTo,
    required bool newestFirst,
    required String cacheKey,
    required String error,
  }) async {
    if (local != null) {
      try {
        if (!await local.isEmpty()) {
          final r = plain
              ? await local.byCategory(categoryKey, newestFirst: newestFirst)
              : await local.search(
                  query: searchQuery,
                  categoryKey: categoryKey,
                  dateFrom: dateFrom,
                  dateTo: dateTo,
                  newestFirst: newestFirst,
                );
          return {
            'results': r,
            'fromCache': true,
            'fromLocal': true,
            'apiError': true,
          };
        }
      } catch (e) {
        debugPrint('RappelService local fallback error: $e');
      }
    }
    if (plain) {
      try {
        final cached = await _getCachedAnyAge(cacheKey);
        if (cached != null) {
          return {'results': cached, 'fromCache': true, 'apiError': true};
        }
      } catch (_) {}
    }
    return {'error': error};
  }

  static Future<List<dynamic>?> _getCached(
      String cacheKey, String lastFetchKey) async {
    final prefs = await SharedPreferences.getInstance();
    final lastFetch = prefs.getInt(lastFetchKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    const fiveMinutes = 5 * 60 * 1000;
    if (now - lastFetch > fiveMinutes) return null;
    return _getCachedAnyAge(cacheKey);
  }

  static Future<List<dynamic>?> _getCachedAnyAge(String cacheKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(cacheKey);
    if (raw == null) return null;
    return jsonDecode(raw) as List<dynamic>;
  }

  static Future<void> _saveCache(
      String cacheKey, String lastFetchKey, List<dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, jsonEncode(data));
    await prefs.setInt(lastFetchKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Rappels récents des marques / catégories suivies ("Mes alertes").
  /// Filtrage côté serveur : un lot "toutes catégories" limité à 100
  /// manquerait la plupart des rappels suivis.
  static Future<List<dynamic>> fetchSubscribedRappels({
    required List<String> brands,
    required List<String> categories,
    LocalRappelStore? local,
    void Function(bool fromLocal)? onSource,
  }) async {
    final clauses = [
      for (final brand in brands)
        'search(marque_produit,"${brand.replaceAll(RegExp(r'["\\]'), '')}")',
      for (final key in categories)
        if (AppConstants.categoryApiValues[key] != null)
          'categorie_produit="${AppConstants.categoryApiValues[key]}"',
    ];
    if (clauses.isEmpty) return [];

    final year = DateTime.now().year - 1;
    final where =
        'date_publication >= "$year-01-01" AND (${clauses.join(' or ')})';
    final url = '${AppConstants.apiBaseUrl}/records?limit=100'
        '&order_by=date_publication%20desc'
        '&where=${Uri.encodeQueryComponent(where)}';

    try {
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('Erreur API: ${response.statusCode}');
      }
      final results =
          List<dynamic>.from(jsonDecode(response.body)['results'] ?? []);
      onSource?.call(false);
      return results;
    } catch (e) {
      if (local != null) {
        List<Map<String, dynamic>>? r;
        try {
          if (!await local.isEmpty()) {
            r = await local.subscribed(brands: brands, categories: categories);
          }
        } catch (_) {}
        if (r != null) {
          onSource?.call(true);
          return r;
        }
      }
      rethrow;
    }
  }

  /// Récupère les N derniers rappels toutes catégories confondues (pour l'accueil).
  /// Utilise order_by=date_publication desc pour obtenir directement les plus récents.
  static Future<List<dynamic>> fetchLatestRappels({
    int limit = 5,
    LocalRappelStore? local,
  }) async {
    try {
      final apiUrl =
          '${AppConstants.apiBaseUrl}/records?limit=$limit&order_by=date_publication%20desc';

      final response = await http
          .get(Uri.parse(apiUrl))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> results =
            List<dynamic>.from(data['results'] ?? []);

        // Tri local en secours si order_by est ignoré par l'API
        results.sort((a, b) {
          final dateA = parseDate(a['date_publication'] ?? '');
          final dateB = parseDate(b['date_publication'] ?? '');
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          return dateB.compareTo(dateA);
        });

        return results.take(limit).toList();
      }
      throw Exception('Erreur API: ${response.statusCode}');
    } catch (e) {
      debugPrint('fetchLatestRappels error: $e');
      if (local != null) {
        var fallback = const <Map<String, dynamic>>[];
        try {
          fallback = await local.latest(limit: limit);
        } catch (_) {}
        if (fallback.isNotEmpty) return fallback;
      }
      // Sans repli, une panne ne doit pas passer pour une absence d'alerte.
      rethrow;
    }
  }

  /// Fetch brand autocomplete suggestions from the RappelConso API.
  /// Uses search() instead of like to avoid the like+group_by bug (VERIFIED 2026-06-16).
  /// Returns [] on error or timeout (graceful degradation — suggestions are non-critical).
  static Future<List<String>> fetchSuggestions(
    String prefix, {
    LocalRappelStore? local,
  }) async {
    final sanitized = prefix.trim().replaceAll('"', '');
    if (sanitized.length < 2) return [];
    try {
      final where = Uri.encodeQueryComponent('search(marque_produit,"$sanitized")');
      final url = '${AppConstants.apiBaseUrl}/records'
          '?where=$where&select=marque_produit&group_by=marque_produit&limit=8';
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['results'] as List? ?? [])
            .map((r) => (r['marque_produit'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // repli local ci-dessous
    }
    if (local != null) {
      try {
        return await local.brandSuggestions(sanitized);
      } catch (_) {}
    }
    return [];
  }

  /// Parse une date au format ISO (yyyy-MM-dd) ou dd/MM/yyyy.
  /// Méthode publique — utilisée par SearchScreen et rappel_screen.dart.
  static DateTime? parseDate(String dateStr) {
    if (dateStr.isEmpty) return null;
    try {
      return DateTime.parse(dateStr);
    } catch (_) {}
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      }
    } catch (_) {}
    return null;
  }
}
