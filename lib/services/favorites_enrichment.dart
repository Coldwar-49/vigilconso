import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/utils/constants.dart';

class EnrichmentOutcome {
  const EnrichmentOutcome({required this.enriched, required this.complete});
  final int enriched;

  /// true si aucun appel API requis n'a échoué.
  final bool complete;
}

/// Complète les favoris enregistrés par d'anciennes versions (JSON incomplet)
/// à partir de l'id : base locale d'abord, puis API. Ne supprime jamais rien.
class FavoritesEnrichment {
  static const _requiredKeys = [
    'identification_produits',
    'distributeurs',
    'sous_categorie_produit',
  ];
  static const _batchSize = 50;

  static int? _parseId(dynamic v) {
    final n = v is int ? v : int.tryParse(v?.toString() ?? '');
    if (n == null || n == 0) return null;
    return n;
  }

  static bool isLossy(Map<String, dynamic> f) {
    if (_parseId(f['id']) == null) return false;
    return _requiredKeys.any((k) => !f.containsKey(k));
  }

  static Future<EnrichmentOutcome> run({LocalRappelStore? local}) async {
    try {
      final favorites = await FavoritesService.getFavorites();
      final ids = <int>{
        for (final f in favorites)
          if (isLossy(f)) _parseId(f['id'])!,
      };
      if (ids.isEmpty) {
        return const EnrichmentOutcome(enriched: 0, complete: true);
      }

      final found = <int, Map<String, dynamic>>{};
      if (local != null) {
        try {
          for (final r in await local.allRaw()) {
            final id = _parseId(r['id']);
            if (id != null && ids.contains(id)) found[id] = r;
          }
        } catch (e) {
          debugPrint('enrichment: store local indisponible: $e');
        }
      }

      var complete = true;
      final missing = ids.where((i) => !found.containsKey(i)).toList()..sort();
      for (var i = 0; i < missing.length; i += _batchSize) {
        final batch = missing.sublist(
            i, i + _batchSize > missing.length ? missing.length : i + _batchSize);
        final requested = batch.toSet();
        try {
          final where = 'id in (${batch.join(',')})';
          final url = '${AppConstants.apiBaseUrl}/records?limit=100'
              '&where=${Uri.encodeQueryComponent(where)}';
          final response = await http
              .get(Uri.parse(url))
              .timeout(const Duration(seconds: 30));
          if (response.statusCode != 200) {
            complete = false;
            continue;
          }
          final data = jsonDecode(response.body);
          final results = data is Map ? data['results'] : null;
          if (results is! List) {
            complete = false;
            continue;
          }
          for (final r in results) {
            if (r is! Map) continue;
            final map = Map<String, dynamic>.from(r);
            final id = _parseId(map['id']);
            if (id != null && requested.contains(id)) found[id] = map;
          }
        } catch (e) {
          debugPrint('enrichment: échec API: $e');
          complete = false;
        }
      }

      final fresh = <String, Map<String, dynamic>>{
        for (final r in found.values) FavoritesService.favoriteKey(r): r,
      };
      final n = await FavoritesService.mergeEnriched(fresh);
      return EnrichmentOutcome(enriched: n, complete: complete);
    } catch (e) {
      debugPrint('enrichment: erreur inattendue: $e');
      return const EnrichmentOutcome(enriched: 0, complete: false);
    }
  }
}
