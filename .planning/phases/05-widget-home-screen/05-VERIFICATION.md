---
phase: 05-widget-home-screen
verified: 2026-12-06T12:00:00Z
status: human_needed
score: 4/4 must-haves verified (statique)
overrides_applied: 0
re_verification:
  previous_status: gaps_found
  previous_score: 3/4
  gaps_closed:
    - "CR-01 : locale fr_FR non initialisée dans l'isolate Workmanager"
    - "WR-01 : pas de refresh widget sur synchro ignorée"
    - "WR-02 : lien widget perdu pendant l'onboarding"
    - "WR-03 : erreurs avalées sans trace"
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "Ajouter le widget depuis le sélecteur Android"
    expected: "Le widget 'Dernier rappel' apparaît et s'ajoute à l'écran d'accueil"
    why_human: "Pas d'appareil Android ; UAT différée (05-UAT.md)"
  - test: "Affichage titre/catégorie/date, état vide, puis appui sur le widget (à froid et à chaud)"
    expected: "Données du rappel le plus récent ; l'appui ouvre la fiche de ce rappel ; état vide ouvre l'accueil"
    why_human: "Rendu RemoteViews et deep link non vérifiables sans appareil"
  - test: "Mise à jour en arrière-plan"
    expected: "Après un cycle Workmanager (ou une synchro ignorée au premier plan), le widget reflète le dernier rappel sans rouvrir l'app, dates en français"
    why_human: "Comportement réel Workmanager/isolate"
---

# Phase 5 : Widget Home Screen - Rapport de re-vérification

**Objectif :** L'utilisateur voit le dernier rappel depuis son écran d'accueil Android sans ouvrir l'app.
**Statut :** human_needed (plus aucun gap bloquant ; seuls des contrôles sur appareil restent)
**Re-vérification :** Oui, après les plans de fermeture 05-05 et 05-06

## Fermeture des gaps (vérifiée dans le code)

| Gap | Statut | Preuve |
|-----|--------|--------|
| CR-01 | FERMÉ | `lib/utils/intl_init.dart` : `ensureFrDateFormatting()` idempotent. Appelé dans `callbackDispatcher` (`background_sync_mobile.dart:14`), `runBackgroundSync` (`background_sync_runner.dart:26`), `WidgetPayload.build` (`widget_payload.dart:40`) et `SyncDateFormat.absolute` (`sync_date_format.dart:19`). Test `test/widget_payload_no_init_test.dart` (build sans init préalable) : passe. |
| CR-01 (silence) | FERMÉ | `runBackgroundSync` journalise l'échec du refresh et retourne `false` (Workmanager réessaie) au lieu d'un `true` trompeur. |
| WR-01 | FERMÉ | `sync_provider.dart:162-164` : `_refreshWidget()` aussi dans la branche throttle (synchro ignorée). Test `widget_refresh_hooks_test.dart` : passe. |
| WR-02 | FERMÉ | `widget_link_host.dart` : lien mémorisé dans `_pending` si `enabled == false`, rejoué dans `didUpdateWidget` à l'activation, via `openWidgetLink` (validation stricte conservée). Tests "pendant onboarding" dans `widget_link_host_test.dart` : passent. |
| WR-03 | FERMÉ | `debugPrint` dans les `catch` de `widget_link_handler.dart` et `widget_link_host.dart`. |

Tests ciblés exécutés (tous verts) : `widget_payload_test`, `widget_payload_no_init_test`, `background_sync_test`, `widget_link_host_test`, `sync_triggers_test`, `widget_refresh_hooks_test`.

## Vérités observables

| # | Vérité | Statut | Preuve |
|---|--------|--------|--------|
| 1 | Widget dans le sélecteur (WDGT-01) | VERIFIE (statique) | Receiver `RappelWidgetProvider` + `res/xml/rappel_widget_info.xml` présents. Confirmation visuelle : humain. |
| 2 | Titre, catégorie, date du dernier rappel (WDGT-02) | VERIFIE (statique) | `WidgetPayload.build` lit `store.latest(limit:1)` ; provider Kotlin alimente RemoteViews. Rendu : humain. |
| 3 | Appui ouvre la fiche (WDGT-03) | VERIFIE (statique) | Lien `rappel_id` -> `WidgetLinkHost` -> `openWidgetLink` -> `RappelDetailsPage`, testé en widget test. Réel : humain. |
| 4 | Mise à jour automatique (SC4, déviation acceptée D-01/D-02) | VERIFIE (statique) | `updatePeriodMillis="3600000"` ; Workmanager 6 h (`frequency: Duration(hours: 6)`) ; refresh à chaque synchro (y compris ignorée). La déviation est consignée dans ROADMAP SC4. Fonctionnement réel de l'isolate : humain. |

## Couverture des exigences

| Exigence | Statut |
|----------|--------|
| WDGT-01 | Satisfaite (statique), UAT appareil en attente |
| WDGT-02 | Satisfaite (statique), UAT appareil en attente |
| WDGT-03 | Satisfaite (statique), UAT appareil en attente |

Aucune exigence orpheline. Note : REQUIREMENTS.md les marque encore `[ ]` / Pending ; à cocher à la clôture de la phase (après UAT ou décision de l'utilisateur).

## Anti-patterns

Aucun bloquant. Reste IN-01 (info : variable inutile, seuil 110 dp en dur) et `catch (_) { return false; }` déjà remplacé par un log dans `callbackDispatcher`.

## Connu / hors périmètre

- `test/widget_test.dart` (template Flutter) échoue depuis avant la phase.
- Suite complète non relancée (consigne) ; seuls les tests ciblés ont été exécutés.
- UAT appareil : 5 tests bloqués (pas d'appareil Android), voir 05-UAT.md.

## Conclusion

CR-01 et WR-01/02/03 sont fermés dans le code et couverts par des tests. Il ne reste que des contrôles sur appareil Android, d'où `human_needed`.

_Vérifié : 2026-12-06_
_Vérificateur : Claude (gsd-verifier)_
