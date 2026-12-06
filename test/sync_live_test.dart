import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/utils/constants.dart';

import 'helpers/test_database.dart';

// Test réseau réel, exécuté uniquement avec LIVE_API=1.
void main() {
  final live = Platform.environment['LIVE_API'] == '1';

  test('le nombre de lignes locales correspond à total_count', () async {
    final store = LocalRappelStore(newTestDatabase());
    final res = await SyncService(store, loadFavorites: () async => []).sync();
    expect(res.success, true);

    final where = Uri.encodeQueryComponent(
        'date_publication >= "${SyncService.sinceDate(DateTime.now())}"');
    final r = await http.get(Uri.parse(
        '${AppConstants.apiBaseUrl}/records?limit=0&where=$where'));
    final total = (jsonDecode(r.body) as Map)['total_count'] as int;
    expect((await store.count() - total).abs(), lessThanOrEqualTo(2));
  },
      skip: live ? false : 'LIVE_API=1 requis',
      timeout: const Timeout(Duration(minutes: 2)));
}
