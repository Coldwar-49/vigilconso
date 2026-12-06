# Phase 5: Widget Home Screen Android - Context

**Gathered:** 2026-12-06
**Status:** Ready for planning

<domain>
## Phase Boundary

Un widget Android (écran d'accueil du téléphone) affiche le dernier rappel (titre, catégorie, date), se met à jour toutes les heures, et ouvre la fiche du rappel au toucher (WDGT-01 à WDGT-03). Android uniquement.

</domain>

<decisions>
## Implementation Decisions

### Fraîcheur des données
- **D-01:** Mise à jour native Android toutes les heures (`updatePeriodMillis`/équivalent `home_widget`) : le widget relit la **base locale** (drift, phase 4), sans appel réseau propre. Pas de tâche dédiée.
- **D-02:** Le widget peut donc avoir jusqu'à 6 h de retard sur l'API (synchro de fond D-10 phase 4). Accepté ; la synchro doit aussi rafraîchir le widget à son issue.
- **D-03:** Hors ligne ou données anciennes : on garde le dernier rappel connu avec une ligne discrète « données du 4 déc. à 14:30 », cohérente avec D-13/D-14/D-16 de la phase 4.

### Contenu et apparence
- **D-04:** Un seul rappel : titre, catégorie, date. Pas de photo, pas de liste.
- **D-05:** Carte aux couleurs de l'app, thème clair/sombre automatique selon le système. Pas de Material You dynamique.

### Rappel affiché
- **D-06:** Le rappel le plus récent, toutes catégories confondues (pas de filtre par abonnements).
- **D-07:** Base locale vide (jamais synchronisé, cf. D-08 phase 4) : message « Ouvrez VigilConso pour charger les rappels » ; un appui ouvre l'app sur l'accueil.

### Toucher
- **D-08:** Appui sur le widget : ouvre directement `RappelDetailsPage` du rappel affiché, app fermée ou ouverte. Retour arrière → accueil de l'app.
- **D-09:** Pas de bouton d'actualisation sur le widget (hors périmètre).

### Claude's Discretion
- Taille(s) et redimensionnement du widget, palette exacte, typographie, icône : à trancher en recherche/UI-SPEC dans le cadre de D-04/D-05.
- Choix du mécanisme de deep link (intent/route) et du paquet `home_widget` : recherche et plan.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Périmètre
- `.planning/ROADMAP.md` — Phase 5 : objectif, 4 critères de succès, 4 plans esquissés
- `.planning/REQUIREMENTS.md` — WDGT-01 à WDGT-03
- `.planning/PROJECT.md` — contraintes projet

### Antécédents
- `.planning/phases/04-mode-offline/04-CONTEXT.md` — D-04 (synchro toutes catégories), D-09/D-10 (synchro de fond 6 h), D-13/D-14/D-16 (indicateurs de date), D-08 (base vide)
- `.planning/phases/04-mode-offline/04-RESEARCH.md` — schéma drift, synchro, `workmanager`

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lib/services/sync_service.dart` et `lib/services/background_sync*.dart` — point d'accroche pour rafraîchir le widget après synchro
- `lib/data/` (base drift) — source du rappel le plus récent et de la date de dernière synchro
- `lib/screens/rappel_details_page.dart` — cible du deep link
- `lib/utils/` (DateUtils) — formatage des dates relatives/absolues (D-16 phase 4)

### Established Patterns
- Services à méthodes statiques, `kIsWeb`/stubs par plateforme (`*_mobile.dart`, `*_stub.dart`) : le code widget doit rester inerte hors Android
- Écrans manipulent des maps `dynamic` et le modèle `Rappel`

### Integration Points
- `android/app/src/main/AndroidManifest.xml` (aucun widget ni deep link déclaré aujourd'hui), `android/app/src/main/res/` (layout XML, `xml/` pour le provider)
- `pubspec.yaml` : `home_widget` à ajouter ; `workmanager` déjà présent
- `lib/main.dart` : réception du lien d'ouverture depuis le widget

</code_context>

<specifics>
## Specific Ideas

- Libellés retenus : « Ouvrez VigilConso pour charger les rappels », « données du 4 déc. à 14:30 ».

</specifics>

<deferred>
## Deferred Ideas

- Photo du produit sur le widget, liste de plusieurs rappels, bouton d'actualisation, filtre par catégories suivies, Material You — écartés pour cette phase.
- Amélioration visuelle de l'écran d'accueil de l'app (demande utilisateur hors phase 5) — à traiter séparément.

</deferred>

---

*Phase: 5-Widget Home Screen Android*
*Context gathered: 2026-12-06*
