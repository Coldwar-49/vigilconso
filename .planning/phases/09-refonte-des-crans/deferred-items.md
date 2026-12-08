# Phase 9 : points hors périmètre

Constatés par lecture du code pendant 09-08, antérieurs au plan.

| Fichier | Constat | Suite |
|---------|---------|-------|
| `lib/widgets/scan_result_view.dart` / `lib/services/scan_lookup_service.dart` | Hors ligne, tous les rappels locaux sont affichés et `totalCount` vaut leur nombre : au-delà de 5, la ligne « {n} autres rappels trouvés. » annonce des rappels déjà visibles. | Corrigé (WR-07, 0c936ac) |
| `lib/screens/contact_screen.dart` | `_sendMessage` appelle `setState` après l'envoi sans vérifier `mounted` : quitter l'écran pendant l'envoi lèverait une erreur. | Corrigé (WR-06, a0b7243) |

Constatés par lecture du code pendant la correction de la revue, antérieurs, non corrigés et non reproduits.

| Fichier | Constat | Suite |
|---------|---------|-------|
| `lib/widgets/scan_result_view.dart` | Avec un seul rappel non affiché, la ligne dit « 1 autres rappels trouvés. » (accord). | Ouvert |
| `lib/screens/search_screen.dart` | `_applyFiltersAndSearch` ne remet pas `_showingHistory` à faux : après une recherche par filtres seuls, champ vide et actif, l'historique pourrait rester affiché à la place des résultats. | Ouvert |
