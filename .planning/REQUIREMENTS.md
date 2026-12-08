# Requirements: VigilConso v2.1 Design

**Defined:** 2026-12-06
**Core Value:** Permettre à n'importe quel consommateur français d'être alerté rapidement et sans friction quand un produit qu'il utilise fait l'objet d'un rappel.

## v2.1 Requirements

### Système de design

- [x] **DSGN-01**: L'utilisateur voit une identité visuelle claire et rassurante en thème clair (blanc, bleu profond, accents verts) (les couleurs de risque grave / modéré / faible sont remplacées par le danger réel affiché sans niveau : phase 09.1, D-02)
- [x] **DSGN-02**: L'utilisateur retrouve la même identité en thème sombre, avec des contrastes lisibles
- [x] **DSGN-03**: Tous les écrans partagent une même échelle typographique et une même grille d'espacements
- [x] **DSGN-04**: Les cartes, boutons, puces, badges de risque et en-têtes sont des composants partagés réutilisés par les écrans

### Écran d'accueil

- [x] **HOME-01**: L'utilisateur voit une barre de recherche mise en avant en haut de l'accueil et peut lancer une recherche en un geste
- [x] **HOME-02**: L'utilisateur voit les dernières alertes sous forme de cartes soignées dès l'ouverture de l'accueil
- [x] **HOME-03**: L'utilisateur peut lancer le scan d'un produit depuis l'accueil, sans passer par un autre onglet
- [x] **HOME-04**: L'utilisateur voit sur l'accueil un résumé de « Mes alertes suivies » avec le nombre de nouveautés par marque ou catégorie

### Écrans

- [x] **SCRN-01**: L'utilisateur voit des listes de rappels, des filtres et des résultats de recherche au nouveau design
- [x] **SCRN-02**: L'utilisateur voit la page de détail d'un rappel (risque, dates, lots, actions) au nouveau design
- [x] **SCRN-03**: L'utilisateur voit les abonnements, « Mes alertes » et les favoris au nouveau design
- [x] **SCRN-04**: L'utilisateur voit le scanner et son résultat, l'écran À propos, le contact et l'onboarding au nouveau design

### Finitions

- [x] **POLISH-01**: L'utilisateur voit les mêmes états de chargement, de liste vide et d'erreur sur tous les écrans
- [x] **POLISH-02**: L'utilisateur lit des libellés correctement accentués, une version d'application cohérente entre l'accueil et À propos, et une description d'À propos exacte
- [x] **POLISH-03**: L'utilisateur peut utiliser l'app avec un contraste conforme AA, des cibles tactiles d'au moins 48 dp, un texte agrandi et des libellés lisibles par un lecteur d'écran
- [x] **POLISH-04**: L'utilisateur voit des transitions et micro-animations sobres, et elles se réduisent quand l'option système « réduire les animations » est activée

## Future Requirements

Reportés hors de la v2.1 :

- **TECH-01** : typage complet des écrans avec `Rappel` (écart accepté en v2.0)
- **QUAL-01** : correctifs des warnings de la revue de code de la phase 6 (`parseDate`, `getFavorites` sur JSON corrompu, chargements concurrents de l'accueil)
- **QUAL-02** : CI `flutter analyze` et `flutter test`
- **STORE-01** : identifiant d'application définitif, keystore de release, licences SDK
- **DEVC-01** : validations sur appareil (push réel, widget Android, contrôles hors ligne)
- **IOS-01** : widget iOS et vérification iOS

## Out of Scope

| Feature | Reason |
|---------|--------|
| Nouvelles fonctionnalités métier (alertes, recherche) | Cette version ne change que le design et la présentation |
| Changement de framework ou de gestion d'état | Flutter + Riverpod restent en place |
| Authentification, comptes utilisateurs | L'API gouvernementale est publique |
| Monétisation | Pas l'objectif de cette version |
| Internationalisation multi-langue | App ciblée FR uniquement |
| Publication sur les stores | L'objectif reste d'être publiable, pas de publier |

## Contrainte transverse

Les 403 tests existants et `flutter analyze` à 0 issue restent verts à la fin de chaque phase.

## Traceability

*Rempli par le roadmapper (2026-12-06).*

| Requirement | Phase | Status |
|-------------|-------|--------|
| DSGN-01 | Phase 7 | Complete |
| DSGN-02 | Phase 7 | Complete |
| DSGN-03 | Phase 7 | Complete |
| DSGN-04 | Phase 7 | Complete |
| HOME-01 | Phase 8 | Complete |
| HOME-02 | Phase 8 | Complete |
| HOME-03 | Phase 8 | Complete |
| HOME-04 | Phase 8 | Complete |
| SCRN-01 | Phase 9 | Complete |
| SCRN-02 | Phase 9 | Complete |
| SCRN-03 | Phase 9 | Complete |
| SCRN-04 | Phase 9 | Complete |
| POLISH-01 | Phase 10 | Complete |
| POLISH-02 | Phase 10 | Complete |
| POLISH-03 | Phase 10 | Complete |
| POLISH-04 | Phase 10 | Complete |

**Coverage:**
- v2.1 requirements: 16 total
- Mapped to phases: 16
- Unmapped: 0

---
*Requirements defined: 2026-12-06*
