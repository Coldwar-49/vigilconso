import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/local_rappel_store.dart';
import '../utils/constants.dart';
import '../utils/gtin.dart';

/// Résultat d'une vérification de code-barres.
/// [clear] n'est renvoyé qu'après un HTTP 200 vide, sans correspondance locale.
enum ScanOutcome { recalled, clear, incomplete, invalid, error }

class ScanLookupResult {
  const ScanLookupResult(
    this.outcome, {
    this.recalls = const [],
    this.gtin,
    this.totalCount = 0,
    this.fromLocal = false,
  });

  final ScanOutcome outcome;
  final List<Map<String, dynamic>> recalls;
  final String? gtin;
  final int totalCount;
  final bool fromLocal;
}

class ScanLookupService {
  ScanLookupService(this.local);

  final LocalRappelStore? local;

  Future<List<Map<String, dynamic>>> _localMatches(String gtin) async {
    try {
      final store = local;
      if (store == null) return const [];
      return await store.findByGtin(gtin);
    } catch (_) {
      return const [];
    }
  }

  Future<ScanLookupResult> _offline(String gtin) async {
    final found = await _localMatches(gtin);
    if (found.isNotEmpty) {
      return ScanLookupResult(ScanOutcome.recalled,
          recalls: found,
          gtin: gtin,
          totalCount: found.length,
          fromLocal: true);
    }
    return ScanLookupResult(ScanOutcome.incomplete, gtin: gtin);
  }

  Future<ScanLookupResult> lookup(String rawCode) async {
    final gtin = normalizeGtin(rawCode);
    if (gtin == null) return const ScanLookupResult(ScanOutcome.invalid);

    final http.Response response;
    try {
      final where = Uri.encodeQueryComponent('gtin="$gtin"');
      response = await http
          .get(Uri.parse(
              '${AppConstants.gtinApiBaseUrl}/records?where=$where&limit=5'))
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return _offline(gtin);
    }
    if (response.statusCode != 200) return _offline(gtin);

    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = (data['results'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (results.isNotEmpty) {
        final total = data['total_count'];
        return ScanLookupResult(ScanOutcome.recalled,
            recalls: results,
            gtin: gtin,
            totalCount: total is int ? total : results.length);
      }
      final found = await _localMatches(gtin);
      if (found.isNotEmpty) {
        return ScanLookupResult(ScanOutcome.recalled,
            recalls: found,
            gtin: gtin,
            totalCount: found.length,
            fromLocal: true);
      }
      return ScanLookupResult(ScanOutcome.clear, gtin: gtin);
    } catch (_) {
      return ScanLookupResult(ScanOutcome.error, gtin: gtin);
    }
  }
}

final scanLookupServiceProvider = Provider<ScanLookupService>(
    (ref) => ScanLookupService(ref.watch(localRappelStoreProvider)));
