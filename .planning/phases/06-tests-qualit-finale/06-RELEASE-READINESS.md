# Phase 6 : Rapport de préparation release

Date : 2026-12-06. Version : `1.1.0+2`.

## (a) Résultats qualité

- `flutter analyze` : No issues found (7 `withOpacity` remplacés par `withValues(alpha: ...)`).
- `flutter test --coverage` : 402 tests passés, 4 ignorés (~4), 0 échec.
- Couverture en lignes (lcov, aucun seuil imposé) :
  - `lib/services/rappel_service.dart` : 104/119 = 87,4 %
  - `lib/services/favorites_service.dart` : 72/73 = 98,6 %
- `widget_test.dart` factice supprimé (plan 06-01).

## (b) Prérequis manuels de soumission

| Point | État constaté | Bloquant store | Décision ou action attendue |
|-------|---------------|----------------|-----------------------------|
| applicationId / namespace | `com.example.vigilconso` (build.gradle.kts l.9 et l.20) | Oui (Play Store refuse `com.example`) | Choisir l'identifiant définitif. Le renommage touche MainActivity/package Kotlin, AndroidManifest, fournisseur de widget, canaux de notification, éventuel google-services, et casserait les abonnements FCM/OneSignal existants |
| Signature release | `signingConfig = signingConfigs.getByName("debug")` (l.33) ; aucun keystore, aucun `android/key.properties` | Oui | Créer un keystore hors dépôt ; `android/key.properties` reste ignoré, ne jamais committer |
| Label application | `android:label="vigilconso"` | Non | Passer en « VigilConso » si souhaité |
| Version | `1.1.0+2` | Non | Confirmer le numéro de version |
| Licences SDK Android | `flutter doctor` : certaines licences non acceptées | A confirmer | Lancer `flutter doctor --android-licenses` (interactif). Le build release a pourtant abouti |
| JDK | Flutter est configuré sur JDK 17.0.2 ; le JDK 8 de PATH n'est pas utilisé par Flutter | Non | Garder JDK 17 pour Gradle |
| Appareil Android | Aucun (seulement Windows et Chrome) ; 5 tests manuels UAT de la phase 5 toujours non exécutés | Non, mais recommandé | Exécuter l'UAT sur un appareil ou émulateur |
| CI | `deploy.yml` ne fait que le build web ; aucun `flutter test`/`flutter analyze` | Non | Ajouter une CI de tests si souhaité |

## (c) Essai de build release (non bloquant)

- Commande : `JAVA_HOME="C:\Program Files\Eclipse Adoptium\jdk-17.0.17.10-hotspot"` puis `flutter build apk --release`.
- Première tentative interrompue par mon timeout de 580 s (Gradle à froid, 583 s), sans conclusion. Seconde tentative : succès en 230,7 s.
- Résultat : `build/app/outputs/flutter-apk/app-release.apk` (81,1 Mo), signé avec la clé debug, donc NON soumettable.
- Avertissement : Flutter prévient que le support de Kotlin 2.2.20 sera bientôt abandonné (cible >= 2.3.20).

## (d) Fragilités connues

- `FavoritesService.getFavorites` lève une `FormatException` sur un JSON corrompu (signalé par 06-01, non corrigé).

## (e) Artefacts JVM parasites (non committés)

Fichiers dans `android/` : `hs_err_pid42628.log`, `hs_err_pid61128.log`, `hs_err_pid64928.log`, `hs_err_pid66084.log`, `replay_pid42628.log`, `replay_pid66084.log`, `java_pid12160.hprof`. Ils sont désormais ignorés par `.gitignore` (`hs_err_pid*.log`, `replay_pid*.log`, `coverage/`, `*.hprof`). Cause probable : mémoire Gradle/JVM (`org.gradle.jvmargs=-Xmx2048m ...` dans `android/gradle.properties`, avec `HeapDumpOnOutOfMemoryError`). A surveiller ; envisager d'augmenter `-Xmx`.

## (f) Décisions requises de l'utilisateur

1. Identifiant d'application définitif (applicationId/namespace) et impact sur FCM/OneSignal.
2. Création et conservation du keystore de release hors dépôt, puis configuration de la signature.
3. Label et version de l'application.
4. Acceptation des licences SDK Android.
5. Exécution de l'UAT manuelle de la phase 5 sur appareil.
6. Faut-il rendre `FavoritesService.getFavorites` robuste au JSON corrompu ?
7. Ajout éventuel d'une CI `flutter test` / `flutter analyze`.
