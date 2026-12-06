import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/subscription_service.dart';
import 'package:vigiconso/utils/constants.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final localRappelStoreProvider = Provider<LocalRappelStore>(
  (ref) => LocalRappelStore(ref.watch(appDatabaseProvider)),
);

/// Accès en lecture/écriture à l'instantané local des rappels (30 jours).
/// Le filtrage texte est fait en Dart (environ 260 lignes) ; aucune requête
/// SQL construite à partir de la saisie utilisateur.
class LocalRappelStore {
  LocalRappelStore(this.db);
  final AppDatabase db;

  Future<int> count() async {
    final c = db.recalls.id.count();
    final row = await (db.selectOnly(db.recalls)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }

  Future<bool> isEmpty() async => (await count()) == 0;

  Future<DateTime?> lastSuccessAt() async {
    final v = await db.readState('lastSuccessAt');
    if (v == null) return null;
    return DateTime.tryParse(v)?.toUtc();
  }

  Future<List<Map<String, dynamic>>> allRaw() async {
    final rows = await db.select(db.recalls).get();
    return rows.map((r) {
      final decoded = jsonDecode(r.raw);
      return Map<String, dynamic>.from(decoded as Map);
    }).toList();
  }

  static DateTime? _date(Map<String, dynamic> r) =>
      RappelService.parseDate(r['date_publication']?.toString() ?? '');

  static List<Map<String, dynamic>> _sorted(
    List<Map<String, dynamic>> list, {
    bool newestFirst = true,
  }) {
    final out = List<Map<String, dynamic>>.from(list);
    out.sort((a, b) {
      final da = _date(a);
      final dbb = _date(b);
      if (da == null && dbb == null) return 0;
      if (da == null) return 1;
      if (dbb == null) return -1;
      return newestFirst ? dbb.compareTo(da) : da.compareTo(dbb);
    });
    return out;
  }

  Future<List<Map<String, dynamic>>> latest({int limit = 5}) async {
    final s = _sorted(await allRaw());
    return s.take(limit).toList();
  }

  static bool matchesCategory(Map<String, dynamic> r, String key) {
    if (key == 'all') return true;
    final apiValue = AppConstants.categoryApiValues[key];
    if (apiValue == null) return false;
    final cat = (r['categorie_produit'] ?? '').toString().toLowerCase();
    if (cat.contains(apiValue.toLowerCase())) return true;
    if (key == 'alimentation') {
      final sub = (r['sous_categorie_produit'] ?? '').toString().toLowerCase();
      return sub.contains('aliment');
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> byCategory(
    String categoryKey, {
    bool newestFirst = true,
  }) async {
    final all = await allRaw();
    return _sorted(
      all.where((r) => matchesCategory(r, categoryKey)).toList(),
      newestFirst: newestFirst,
    );
  }

  Future<List<Map<String, dynamic>>> search({
    String query = '',
    String categoryKey = 'all',
    String? dateFrom,
    String? dateTo,
    bool newestFirst = true,
  }) async {
    final q = query.trim().toLowerCase();
    final from = dateFrom == null ? null : DateTime.tryParse(dateFrom);
    final toRaw = dateTo == null ? null : DateTime.tryParse(dateTo);
    final to = toRaw == null
        ? null
        : DateTime(toRaw.year, toRaw.month, toRaw.day, 23, 59, 59, 999);

    bool textMatch(Map<String, dynamic> r) {
      if (q.isEmpty) return true;
      return ['libelle', 'modeles_ou_references', 'marque_produit']
          .any((k) => (r[k] ?? '').toString().toLowerCase().contains(q));
    }

    bool dateMatch(Map<String, dynamic> r) {
      if (from == null && to == null) return true;
      final d = _date(r);
      if (d == null) return false;
      if (from != null && d.isBefore(from)) return false;
      if (to != null && d.isAfter(to)) return false;
      return true;
    }

    final all = await allRaw();
    return _sorted(
      all
          .where((r) =>
              matchesCategory(r, categoryKey) && textMatch(r) && dateMatch(r))
          .toList(),
      newestFirst: newestFirst,
    );
  }

  Future<List<Map<String, dynamic>>> subscribed({
    required List<String> brands,
    required List<String> categories,
  }) async {
    if (brands.isEmpty && categories.isEmpty) return [];
    final all = await allRaw();
    return _sorted(
      all
          .where((r) => SubscriptionService.matchesSubscriptions(
                (r['marque_produit'] ?? '').toString(),
                (r['categorie_produit'] ?? '').toString(),
                brands,
                categories,
              ))
          .toList(),
    );
  }

  Future<List<Map<String, dynamic>>> findByGtin(String normalizedGtin) async {
    final ids = await (db.select(db.recallGtins)
          ..where((t) => t.gtin.equals(normalizedGtin)))
        .map((r) => r.recallId)
        .get();
    if (ids.isEmpty) return [];
    final rows =
        await (db.select(db.recalls)..where((t) => t.id.isIn(ids))).get();
    return _sorted(rows
        .map((r) => Map<String, dynamic>.from(jsonDecode(r.raw) as Map))
        .toList());
  }

  Future<Map<String, dynamic>?> findById(int id) async {
    final row = await (db.select(db.recalls)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    return Map<String, dynamic>.from(jsonDecode(row.raw) as Map);
  }

  Future<List<String>> brandSuggestions(String prefix, {int limit = 8}) async {
    final p = prefix.trim().toLowerCase();
    if (p.isEmpty) return [];
    final rows = await db.select(db.recalls).get();
    final seen = <String>{};
    final out = <String>[];
    for (final r in rows) {
      final m = r.marque?.trim();
      if (m == null || m.isEmpty) continue;
      if (!m.toLowerCase().startsWith(p)) continue;
      if (seen.add(m.toLowerCase())) out.add(m);
    }
    out.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return out.take(limit).toList();
  }

  Future<void> replaceSnapshot({
    required List<Map<String, dynamic>> records,
    required Map<int, Set<String>> gtinsByRecallId,
    required DateTime syncedAtUtc,
  }) async {
    final recallRows = <RecallsCompanion>[];
    final ids = <int>{};
    for (final r in records) {
      final id = r['id'];
      if (id is! int) continue;
      if (!ids.add(id)) continue;
      recallRows.add(RecallsCompanion.insert(
        id: Value(id),
        datePublication: Value(RappelService.parseDate(
            r['date_publication']?.toString() ?? '')?.toUtc()),
        categorie: Value(r['categorie_produit']?.toString()),
        marque: Value(r['marque_produit']?.toString()),
        raw: jsonEncode(r),
      ));
    }
    final gtinRows = <RecallGtinsCompanion>[];
    gtinsByRecallId.forEach((recallId, gtins) {
      if (!ids.contains(recallId)) return;
      for (final g in gtins) {
        gtinRows.add(RecallGtinsCompanion.insert(gtin: g, recallId: recallId));
      }
    });

    await db.transaction(() async {
      await db.delete(db.recallGtins).go();
      await db.delete(db.recalls).go();
      await db.batch((b) {
        b.insertAll(db.recalls, recallRows);
        b.insertAll(db.recallGtins, gtinRows, mode: InsertMode.insertOrIgnore);
      });
      await db.writeState('lastSuccessAt', syncedAtUtc.toIso8601String());
    });
  }
}
