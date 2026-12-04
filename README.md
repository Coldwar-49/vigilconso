# VigilConso

Application Flutter pour suivre les rappels de produits publiés en France sur [RappelConso](https://data.economie.gouv.fr/explore/dataset/rappelconso-v2-gtin-espaces/) (DGCCRF).

Objectif : être alerté rapidement quand un produit que l'on utilise fait l'objet d'un rappel.

Version web : https://coldwar-49.github.io/vigilconso/

> Projet en cours de développement (v2.0). L'application n'est pas publiée sur les stores.

## Fonctionnalités

- Rappels par catégorie, avec fiche détaillée (photos, risques, lots, dates clés, lien officiel, partage)
- Recherche dans toutes les catégories, avec suggestions de marques et historique
- Filtres (niveau de risque, dates, marque, lu / non lu) et tri
- Favoris enregistrés sur l'appareil
- Alertes : suivi de marques et de catégories, avec un fil dédié
- Notifications push via OneSignal (Android et iOS)
- Scan de code-barres
- Thème clair et sombre

## Feuille de route

| Phase | Contenu | État |
|-------|---------|------|
| 1 | Recherche et filtres | Livrée |
| 2 | Refactoring et qualité technique | Livrée |
| 3 | Alertes personnalisées | Développée, validation à terminer |
| 4 | Mode hors ligne | En préparation |
| 5 | Widget d'écran d'accueil Android | À venir |
| 6 | Tests et finalisation | À venir |

## Démarrage

Prérequis : [Flutter](https://docs.flutter.dev/get-started/install) (canal stable).

```bash
git clone https://github.com/Coldwar-49/vigilconso.git
cd vigilconso
flutter pub get
flutter run
```

### Options de compilation

Elles se passent avec `--dart-define` :

| Variable | Rôle | Si absente |
|----------|------|------------|
| `ONESIGNAL_APP_ID` | Identifiant OneSignal pour les notifications push | OneSignal n'est pas initialisé |
| `NEWSLETTER_API_URL` | Adresse du backend utilisé par le formulaire de contact | `http://10.0.2.2:3000` (émulateur Android) |

```bash
flutter run \
  --dart-define=ONESIGNAL_APP_ID=votre-app-id \
  --dart-define=NEWSLETTER_API_URL=https://votre-api.example
```

## Backend (newsletter et contact)

Le dossier `newsletter-api/` contient un serveur Node.js (Express, nodemailer) pour la newsletter hebdomadaire et le formulaire de contact.

```bash
cd newsletter-api
npm install
cp .env.example .env   # puis renseigner les valeurs SMTP
node index.js
```

Le serveur écoute sur le port 3000 par défaut. Ne commitez jamais le fichier `.env`.

## Automatisations GitHub

- **Déploiement web** (`.github/workflows/deploy.yml`) : chaque push sur `main` compile la version web et la publie sur GitHub Pages.
- **Vérification des alertes** (`.github/workflows/check_alerts.yml`) : toutes les 6 heures, `scripts/check_and_notify.py` recherche de nouveaux rappels et envoie une notification. Le secret `ONESIGNAL_API_KEY` doit être défini dans le dépôt.

## Organisation du code

```
lib/
  models/     modèles de données
  providers/  état (Riverpod)
  screens/    écrans
  services/   API, favoris, abonnements, notifications
  utils/      constantes et fonctions communes
  widgets/    composants réutilisables
test/         tests unitaires et de widgets
```

## Vérifications

```bash
flutter analyze
flutter test
```

## Données

Les informations proviennent du jeu de données public RappelConso. VigilConso n'est pas une application officielle : en cas de doute sur un produit, consultez la fiche sur [rappel.conso.gouv.fr](https://rappel.conso.gouv.fr/).
