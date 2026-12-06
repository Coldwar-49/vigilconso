import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_rappel_store.dart';
import '../utils/constants.dart';
import '../utils/gtin.dart';
import '../utils/image_utils.dart';
import 'favorites_service.dart';
import 'image_store.dart';

class SyncResult {
  const SyncResult({
    required this.success,
    this.recordCount = 0,
    this.error,
    this.networkError = false,
    this.skipped = false,
    this.imagePrefetch,
  });

  final bool success;
  final int recordCount;
  final String? error;
  final bool networkError;
  final bool skipped;

  /// Se termine quand le prefetch d'images (Wi-Fi) est fini ; jamais en erreur.
  /// null si aucun prefetch n'a été lancé.
  final Future<void>? imagePrefetch;
}

/// Synchronisation de l'instantané des 30 derniers jours.
/// Aucune dépendance Riverpod / BuildContext : utilisable en tâche de fond.
class SyncService {
  SyncService(
    this.store, {
    this.images,
    Future<List<Map<String, dynamic>>> Function()? loadFavorites,
    DateTime Function()? clock,
  })  : _loadFavorites = loadFavorites ?? _defaultLoadFavorites,
        _clock = clock ?? DateTime.now;

  final LocalRappelStore store;
  final ImageStore? images;
  final Future<List<Map<String, dynamic>>> Function() _loadFavorites;
  final DateTime Function() _clock;

  static const int _maxRecords = 20000;
  static const Duration _timeout = Duration(seconds: 30);

  static Future<SyncResult>? _inFlight;
  static Future<void>? _prefetchInFlight;

  static Future<List<Map<String, dynamic>>> _defaultLoadFavorites() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return FavoritesService.getFavorites();
  }

  /// Date locale (now) moins offlineWindowDays, au format YYYY-MM-DD.
  static String sinceDate(DateTime now) {
    final d = DateTime(now.year, now.month, now.day - AppConstants.offlineWindowDays);
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<SyncResult> sync({bool allowImagePrefetch = false}) {
    final running = _inFlight;
    if (running != null) return running;
    final f = _run(allowImagePrefetch).whenComplete(() => _inFlight = null);
    _inFlight = f;
    return f;
  }

  static bool _isNetworkError(Object e) =>
      e is SocketException || e is TimeoutException || e is http.ClientException;

  Future<List> _fetchList(Uri uri) async {
    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) throw StateError('Réponse inattendue');
    return decoded;
  }

  Future<SyncResult> _run(bool allowImagePrefetch) async {
    const failure = 'Synchronisation impossible';
    final int count;
    try {
      final since = sinceDate(_clock());
      final where = Uri.encodeQueryComponent('date_publication >= "$since"');
      final recallsUri =
          Uri.parse('${AppConstants.apiBaseUrl}/exports/json?where=$where');
      final gtinUri = Uri.parse(
          '${AppConstants.gtinApiBaseUrl}/exports/json?select=id,gtin&where=$where');

      final results = await Future.wait([_fetchList(recallsUri), _fetchList(gtinUri)]);
      final rawRecords = results[0];
      final rawGtins = results[1];

      if (rawRecords.isEmpty) throw StateError('Liste vide');
      if (rawRecords.length > _maxRecords) throw StateError('Trop de lignes');

      final records = <Map<String, dynamic>>[
        for (final r in rawRecords)
          if (r is Map && r['id'] is int) Map<String, dynamic>.from(r),
      ];
      if (records.isEmpty) throw StateError('Aucun enregistrement valide');

      final gtinsByRecallId = <int, Set<String>>{};
      for (final g in rawGtins) {
        if (g is! Map || g['id'] is! int) continue;
        final raw = g['gtin'];
        if (raw == null) continue;
        final n = normalizeGtin(raw.toString());
        if (n == null) continue;
        gtinsByRecallId.putIfAbsent(g['id'] as int, () => <String>{}).add(n);
      }

      await store.replaceSnapshot(
        records: records,
        gtinsByRecallId: gtinsByRecallId,
        syncedAtUtc: _clock().toUtc(),
      );
      count = await store.count();
    } catch (e) {
      debugPrint('SyncService error: $e');
      return SyncResult(
        success: false,
        error: failure,
        networkError: _isNetworkError(e),
      );
    }

    Future<void>? prefetch;
    final imgs = images;
    if (imgs != null) {
      try {
        final keep = <String>{};
        for (final r in await store.allRaw()) {
          final u = ImageUtils.firstImageUrl(r['liens_vers_les_images']);
          if (u != null) keep.add(u);
        }
        for (final f in await _loadFavorites()) {
          keep.addAll(ImageUtils.extractImageUrls(f['liens_vers_les_images']));
        }
        await imgs.retainOnly(keep);
        if (allowImagePrefetch) {
          _prefetchInFlight ??= (() async {
            try {
              await imgs.downloadAll(keep);
            } catch (e) {
              debugPrint('SyncService image prefetch error: $e');
            }
          })()
              .whenComplete(() => _prefetchInFlight = null);
          prefetch = _prefetchInFlight;
        }
      } catch (e) {
        debugPrint('SyncService image error: $e');
      }
    }
    return SyncResult(success: true, recordCount: count, imagePrefetch: prefetch);
  }
}
