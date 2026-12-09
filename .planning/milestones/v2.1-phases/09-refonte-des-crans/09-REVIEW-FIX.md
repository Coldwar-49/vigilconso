---
phase: 09-refonte-des-crans
fixed_at: 2026-12-08T00:00:00Z
review_path: .planning/phases/09-refonte-des-crans/09-REVIEW.md
iteration: 1
findings_in_scope: 9
fixed: 9
skipped: 0
status: all_fixed
---

# Phase 9 : rapport de correction de la revue de code

**Revue source :** `09-REVIEW.md`
**Périmètre :** bloquant et avertissements (CR-01, WR-01 à WR-08). Les quatre points « Information » (IN-01 à IN-04) ne sont pas traités.
**Itération :** 1

**Bilan :**
- Constats dans le périmètre : 9
- Corrigés : 9
- Écartés : 0

**Vérification :** `flutter test` : 780 réussis, 4 ignorés (764 réussis avant correction). `flutter analyze` : aucun problème.

Chaque constat a été reproduit par un test qui échouait avant le correctif, y compris ceux que la revue n'avait pas reproduits (WR-03, WR-05). Rien n'a été essayé sur un appareil.

La mention « à confirmer à la main » signale un correctif de logique ou d'état : les tests passent, mais le comportement mérite un essai dans l'application.

## Constats corrigés

### CR-01 : liste vide après filtrage depuis une page 2 ou plus

**Statut :** corrigé, à confirmer à la main
**Commit :** 83725d8
**Fichiers :** `lib/screens/rappel_screen.dart`, `test/rappel_list_screen_states_test.dart`
**Correctif :** retour à la page 1 quand la recherche change ou est effacée ; la page courante est bornée à la dernière page existante (rechargement plus court).
**Écart avec la revue :** les puces de tri ne ramènent pas à la page 1. Le tri ne change pas le nombre de résultats, il ne peut donc pas produire de liste vide.

### WR-01 : squelette de chargement avant l'erreur du Fil

**Statut :** corrigé
**Commit :** 10657cd
**Fichiers :** `lib/providers/mes_alertes_provider.dart`, `test/mes_alertes_error_test.dart`
**Correctif :** réessai automatique désactivé sur `alertesRappelsProvider`.
**Conséquence :** après un échec passager, la relance passe par « Réessayer », le tirer-pour-actualiser ou une synchro réussie.

### WR-02 : erreur non interceptée au tirer-pour-actualiser du Fil

**Statut :** corrigé
**Commit :** 32e119d
**Fichiers :** `lib/screens/mes_alertes_screen.dart`, `test/mes_alertes_error_test.dart`
**Correctif :** `try/catch` autour de l'actualisation ; l'état d'erreur du provider reste affiché.

### WR-03 : « tous les rappels » sous un titre de catégorie

**Statut :** corrigé, à confirmer à la main
**Commit :** 9678e1b
**Fichiers :** `lib/providers/rappel_provider.dart`, `test/rappel_provider_test.dart`
**Correctif :** réessai automatique désactivé sur `rappelServiceProvider`. Le test a confirmé qu'une requête sur `all` repartait seule et remplaçait l'erreur de la catégorie.

### WR-04 : état d'erreur de la recherche bloqué

**Statut :** corrigé, à confirmer à la main
**Commit :** 725a00c
**Fichiers :** `lib/screens/search_screen.dart`, `test/search_screen_design_test.dart`
**Correctif :** « Effacer » remet l'erreur à zéro ; « Réessayer » appelle `_applyFiltersAndSearch`, qui gère aussi les filtres seuls.
**Ajout :** vider le champ au clavier quitte également l'état d'erreur (même blocage, non cité par la revue).

### WR-05 : deux écrans fermés pour une seule lecture

**Statut :** corrigé, à confirmer sur appareil
**Commit :** 15ff445
**Fichiers :** `lib/screens/barcode_scanner.dart`, `test/scrn04_design_test.dart`
**Correctif :** une détection est ignorée si l'écran caméra n'est plus la route courante.
**Écart avec la revue :** pas de drapeau `handled`. Le test de la route courante couvre aussi une détection reçue pendant la fermeture par la flèche retour, reproduite en test.

### WR-06 : `setState` après un envoi sans vérifier `mounted`

**Statut :** corrigé
**Commit :** a0b7243
**Fichiers :** `lib/screens/contact_screen.dart`, `test/contact_dispose_test.dart`
**Correctif :** `if (!mounted) return;` après l'envoi et en tête du `catch`.

### WR-07 : nombre d'« autres rappels » faux pour les résultats locaux

**Statut :** corrigé, à confirmer à la main
**Commit :** 0c936ac
**Fichiers :** `lib/widgets/scan_result_view.dart`, `test/scrn04_design_test.dart`, `test/scanner_offline_test.dart`
**Correctif :** le nombre annoncé est `totalCount - recalls.length`.
**Tests existants modifiés :** trois fixtures décrivaient des états que le service ne produit pas (par exemple 1 rappel local affiché pour un total de 8). Elles suivent maintenant le service, et l'attente « 3 autres rappels » du cas local devient « aucune ligne ».

### WR-08 : suppression de favoris et écran fermé pendant l'écriture

**Statut :** corrigé
**Commit :** 76ad23e
**Fichiers :** `lib/screens/favorites_screen.dart`, `test/favorites_remove_dispose_test.dart`
**Correctif :** le conteneur Riverpod est capturé avant le premier `await`, puis le provider est invalidé sans condition.

## Remarques hors périmètre

Deux points vus pendant la correction sont consignés dans `deferred-items.md`, sans correction.

---

_Correction : 2026-12-08_
_Correcteur : Claude (gsd-code-fixer)_
_Itération : 1_
