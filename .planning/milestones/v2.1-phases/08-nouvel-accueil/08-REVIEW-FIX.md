---
phase: 08-nouvel-accueil
fixed_at: 2026-12-07T16:29:13Z
review_path: .planning/phases/08-nouvel-accueil/08-REVIEW.md
iteration: 1
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 8 : corrections de la revue de code

**Résultats finaux :** `flutter test` : 642 réussis, 4 ignorés, 0 échec (avant corrections : 632 réussis, 4 ignorés). `flutter analyze` : aucun problème.

Les 4 constats du périmètre sont corrigés. CR-01, WR-02 et WR-03 touchent à la logique : une vérification manuelle reste à faire.

## Corrections

### CR-01 : identifiant lu / non lu (à vérifier manuellement)

**Commit :** ab73dd9
**Fichiers :** `lib/services/read_status_service.dart`, `lib/screens/search_screen.dart`, `test/read_status_service_test.dart`, `test/read_status_numero_fiche_test.dart` (nouveau)

`getRappelId` retient `numero_fiche`, puis `reference_fiche`, puis `libelle` ; une valeur vide compte comme absente.

Vérifications préalables :
- API publique, le 07/12/2026 : `numero_fiche` figure au schéma, renseigné sur les 19 425 fiches, sans doublon.
- Base locale : la colonne `raw` conserve l'enregistrement complet (synchro sans `select`).
- Modèle : pas de champ typé, mais `Rappel.fromJson(...).toJson()` conserve le champ via `raw`.

Seul écrivain : `RappelDetailsPage`, y compris quand elle est ouverte par le lien du widget d'écran d'accueil. Les lecteurs (accueil et badge, compteurs de suivi, liste d'un suivi, Fil, liste, recherche) passent par `getRappelId` ; le filtre de recherche en avait une copie, remplacée. L'écouteur de notification de `lib/main.dart` ne touche pas au statut de lecture.

La clé des favoris est inchangée. Aucune préférence n'est supprimée ni migrée : les anciennes marques par libellé restent stockées mais ne correspondent plus, donc **les rappels déjà lus réapparaissent non lus**.

### WR-01 : `ref` après fermeture de la liste d'un suivi

**Commit :** 7985630
**Fichiers :** `lib/screens/follow_rappels_screen.dart`, `test/follow_rappels_screen_test.dart`

Retour anticipé si l'écran est démonté après la synchro. Le test levait le `StateError` avant la correction.

### WR-02 : panne affichée comme « Aucune alerte disponible. » (à vérifier manuellement)

**Commit :** 2c10c44
**Fichiers :** `lib/services/rappel_service.dart`, `lib/screens/home_screen.dart`, `test/offline_fallback_test.dart`, `test/home_screen_states_test.dart`

`fetchLatestRappels` lève quand l'API échoue et qu'aucune donnée locale n'existe. L'accueil garde les cartes déjà affichées. Les tests ajoutés ou adaptés échouaient sans la correction.

Ajout au-delà de la suggestion, texte à valider au regard de l'UI-SPEC : « Alertes non actualisées. Tirez vers le bas pour réessayer. »

### WR-03 : anciens compteurs présentés comme à jour (à vérifier manuellement)

**Commit :** ed00055
**Fichiers :** `lib/providers/follow_summary_provider.dart`, `lib/widgets/home/follow_summary_section.dart`, `lib/screens/follow_rappels_screen.dart` et leurs tests

Le compte et la liste restent affichés avec une mention. Un échec de relecture des rappels lus est signalé de la même façon. `anyError` est remplacé par `anyUnavailable` et `anyStale`.

Textes à valider :
- « Compteurs non actualisés. Tirez vers le bas pour réessayer. »
- « Liste non actualisée. Vérifiez votre connexion, puis tirez vers le bas. »
- Libellé d'accessibilité : suffixe « , non actualisé ».

## Non traités

IN-01 à IN-05 (hors périmètre).

---

_Fixer : Claude (gsd-code-fixer)_
_Itération : 1_
