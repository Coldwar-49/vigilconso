// Données du résumé « Mes alertes suivies » (HOME-04, D-08, D-09).
// Une requête par suivi : une grosse catégorie n'évince pas les marques.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/services/subscription_service.dart';
import 'package:vigiconso/utils/constants.dart';

/// Un suivi : marque (valeur saisie) ou catégorie (clé AppConstants). Égalité par valeur.
typedef Follow = ({bool isBrand, String value});
typedef FollowResult = ({List<Rappel> rappels, bool fromLocal});

/// Rappels d'un seul suivi : même fonction et même filtre que le Fil, un seul élément (HOME-04, D-11).
final followRappelsProvider =
    FutureProvider.autoDispose.family<FollowResult, Follow>((ref, f) async {
  var fromLocal = false;
  final brands = f.isBrand ? [f.value] : const <String>[];
  final categories = f.isBrand ? const <String>[] : [f.value];
  final raw = await RappelService.fetchSubscribedRappels(
    brands: brands,
    categories: categories,
    local: ref.read(localRappelStoreProvider),
    // La source reste propre au suivi : le bandeau hors ligne appartient au Fil.
    onSource: (v) => fromLocal = v,
  );
  final rappels = raw
      .map(Rappel.fromJson)
      .where((r) => SubscriptionService.matchesSubscriptions(
          r.marqueProduit, r.categorieProduit ?? '', brands, categories))
      .toList();
  return (rappels: rappels, fromLocal: fromLocal);
}, retry: (_, __) => null);

class FollowSummaryLine {
  const FollowSummaryLine({
    required this.follow,
    required this.label,
    required this.order,
    this.unread,
    this.loading = false,
    this.error = false,
    this.fromLocal = false,
  });

  final Follow follow;

  /// Marque telle que saisie ; catégorie : libellé d'AppConstants.
  final String label;

  /// Rang d'origine : marques (ordre d'ajout) puis catégories.
  final int order;

  /// null = inconnu (jamais affiché comme 0).
  final int? unread;
  final bool loading;
  final bool error;
  final bool fromLocal;
}

class FollowSummary {
  const FollowSummary(this.lines);

  /// Toutes les lignes, triées.
  final List<FollowSummaryLine> lines;

  bool get isEmpty => lines.isEmpty;
  /// Au moins un compte inconnu à cause d'une erreur.
  bool get anyUnavailable => lines.any((l) => l.error && l.unread == null);

  /// Au moins un ancien compte conservé après un rechargement en échec.
  bool get anyStale => lines.any((l) => l.error && l.unread != null);
  bool get anyFromLocal => lines.any((l) => l.fromLocal);
}

/// Tri d'affichage (UI-SPEC § 2) : si une ligne est en chargement, ordre d'origine ;
/// sinon non-lus décroissants, marque avant catégorie, puis ordre d'ajout ;
/// comptes inconnus en dernier.
List<FollowSummaryLine> sortFollowLines(List<FollowSummaryLine> lines) {
  final loading = lines.any((l) => l.loading);
  return [...lines]..sort((a, b) {
      if (!loading) {
        // -1 place les comptes inconnus après les zéros.
        final byUnread = (b.unread ?? -1).compareTo(a.unread ?? -1);
        if (byUnread != 0) return byUnread;
        if (a.follow.isBrand != b.follow.isBrand) {
          return a.follow.isBrand ? -1 : 1;
        }
      }
      return a.order.compareTo(b.order);
    });
}

/// Nombre de non-lus : ids calculés sur rappel.toJson(), id vide ignoré.
int countUnread(List<Rappel> rappels, Set<String> readIds) =>
    rappels.where((r) {
      final id = ReadStatusService.getRappelId(r.toJson());
      return id.isNotEmpty && !readIds.contains(id);
    }).length;

final followSummaryProvider =
    Provider.autoDispose<AsyncValue<FollowSummary>>((ref) {
  final subsAsync = ref.watch(subscriptionProvider);
  if (!subsAsync.hasValue) {
    return subsAsync.hasError
        ? AsyncError(subsAsync.error!, subsAsync.stackTrace!)
        : const AsyncLoading();
  }
  final subs = subsAsync.value!;
  final follows = <Follow>[
    for (final brand in subs.brands) (isBrand: true, value: brand),
    for (final key in subs.categories) (isBrand: false, value: key),
  ];
  final readAsync = ref.watch(readIdsProvider);

  final lines = <FollowSummaryLine>[];
  for (final (order, f) in follows.indexed) {
    final r = ref.watch(followRappelsProvider(f));
    final label =
        f.isBrand ? f.value : AppConstants.categories[f.value] ?? f.value;
    // hasValue avant isLoading : un rechargement garde le compte affiché.
    if (r.hasValue && readAsync.hasValue) {
      lines.add(FollowSummaryLine(
        follow: f,
        label: label,
        order: order,
        unread: countUnread(r.value!.rappels, readAsync.value!),
        // Rechargement en échec : l'ancien compte reste, signalé comme tel.
        error: (r.hasError && !r.isLoading) ||
            (readAsync.hasError && !readAsync.isLoading),
        fromLocal: r.value!.fromLocal,
      ));
    } else {
      final error = r.hasError || readAsync.hasError;
      lines.add(FollowSummaryLine(
        follow: f,
        label: label,
        order: order,
        error: error,
        loading: !error,
      ));
    }
  }
  return AsyncData(FollowSummary(sortFollowLines(lines)));
});
