import 'package:intl/intl.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/utils/intl_init.dart';
import 'package:vigiconso/utils/sync_date_format.dart';

const String kWidgetProviderName = 'com.example.vigilconso.RappelWidgetProvider';

typedef WidgetRefresher = Future<void> Function(LocalRappelStore);

/// Instantané des données affichées par le widget (D-04, D-06, D-07).
class WidgetPayload {
  const WidgetPayload({
    this.rappelId,
    this.titre = '',
    this.categorie = '',
    this.datePub = '',
    this.syncedAt = '',
  });

  final int? rappelId;
  final String titre;
  final String categorie;
  final String datePub;
  final String syncedAt;

  bool get isEmpty => rappelId == null;

  Map<String, String> toPrefs() => {
        'rappel_id': rappelId?.toString() ?? '',
        'titre': titre,
        'categorie': categorie,
        'date_pub': datePub,
        'synced_at': syncedAt,
      };

  static String _text(Object? v) => v?.toString().trim() ?? '';

  static Future<WidgetPayload> build(LocalRappelStore store) async {
    await ensureFrDateFormatting(); // CR-01 : isolate de fond
    final list = await store.latest(limit: 1);
    if (list.isEmpty) return const WidgetPayload();
    final r = list.first;
    final id = r['id'];
    if (id is! int) return const WidgetPayload();

    var titre = _text(r['libelle']);
    if (titre.isEmpty) titre = _text(r['libelle_produit']);
    if (titre.isEmpty) titre = 'Produit sans nom';

    final d = RappelService.parseDate(_text(r['date_publication']));
    final datePub = d == null ? '' : DateFormat('d MMM yyyy', 'fr_FR').format(d);

    final last = await store.lastSuccessAt();
    final syncedAt =
        last == null ? '' : 'données du ${SyncDateFormat.absolute(last)}';

    return WidgetPayload(
      rappelId: id,
      titre: titre,
      categorie: _text(r['categorie_produit']),
      datePub: datePub,
      syncedAt: syncedAt,
    );
  }
}
