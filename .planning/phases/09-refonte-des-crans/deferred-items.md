# Phase 9 : points hors périmètre

Constatés par lecture du code pendant 09-08, antérieurs au plan, non corrigés.

| Fichier | Constat |
|---------|---------|
| `lib/widgets/scan_result_view.dart` / `lib/services/scan_lookup_service.dart` | Hors ligne, tous les rappels locaux sont affichés et `totalCount` vaut leur nombre : au-delà de 5, la ligne « {n} autres rappels trouvés. » annonce des rappels déjà visibles. |
| `lib/screens/contact_screen.dart` | `_sendMessage` appelle `setState` après l'envoi sans vérifier `mounted` : quitter l'écran pendant l'envoi lèverait une erreur. |
