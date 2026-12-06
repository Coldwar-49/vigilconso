import 'package:flutter/material.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/widget_link.dart';

/// Clé du navigateur racine, utilisée pour la navigation depuis le widget.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Ouvre la fiche du rappel désigné par un lien widget (D-08).
/// T-5-01 : le lien est analysé strictement et seule une fiche résolue dans
/// la base locale est ouverte ; l'URI n'est jamais utilisé comme URL.
Future<void> openWidgetLink(
  Uri? uri,
  LocalRappelStore store, {
  GlobalKey<NavigatorState>? key,
}) async {
  try {
    final link = parseWidgetLink(uri);
    if (link is! WidgetLinkRappel) return;
    final rappel = await store.findById(link.id);
    if (rappel == null) return;
    final nav = (key ?? appNavigatorKey).currentState;
    if (nav == null) return;
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute<void>(
      builder: (_) => RappelDetailsPage(rappel: rappel),
    ));
  } catch (e) {
    // Jamais de propagation : un lien invalide ne doit rien casser.
    debugPrint('openWidgetLink: $e');
  }
}
