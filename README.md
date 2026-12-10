# Épure — launcher minimaliste pour iPhone

Liste d'apps en texte (widget + accueil), verrouillage des apps addictives,
déverrouillage par respiration ou pompes, série de jours et thèmes.

## Ce que fait l'app

| Fonction | Comment |
|---|---|
| Écran d'accueil épuré | Widget Épure (moyen / grand) + onglet Accueil avec horloge |
| Verrouiller les distractions | Groupes « Toujours » ou « Horaire », via une automatisation Raccourcis |
| Déverrouiller | Respiration guidée ou pompes (capteur de proximité, sans caméra) |
| Habitudes | Série 🔥 + calendrier, objectif de déverrouillages max par jour |
| Personnalisation | 7 thèmes, couleurs, police, fond d'écran exportable dans Photos |

## Limites iOS (à connaître)

- iOS n'autorise pas une app tierce à **remplacer** l'écran d'accueil : on utilise un widget.
- Le blocage « Temps d'écran » (Screen Time API) est réservé aux apps validées par Apple :
  avec Sideloadly, Épure passe par **Raccourcis › Automatisation › App est ouverte**.
- Compte Apple gratuit : l'app expire au bout de **7 jours** (Sideloadly peut la rafraîchir).
- Les limites « temps passé par jour » ne sont pas mesurables sans Screen Time API :
  Épure accorde un accès de 5 à 60 min après l'exercice.

## Compiler l'IPA (GitHub Actions, aucun Mac nécessaire)

1. Pousse ce dossier sur un dépôt GitHub (branche `main`).
2. Onglet **Actions** › **Build IPA** : la compilation démarre (≈ 5 min).
3. Télécharge l'artefact **Epure-ipa** (zip contenant `Epure.ipa`).

## Installer avec Sideloadly

1. Branche l'iPhone, ouvre Sideloadly, glisse `Epure.ipa`.
2. Entre ton identifiant Apple › **Start**.
3. iPhone : Réglages › Général › VPN et gestion de l'appareil › fais confiance au profil.
4. iOS 16+ : active le **Mode développeur** (Réglages › Confidentialité et sécurité).

## Configurer (5 min)

1. Ouvre Épure et suis l'introduction.
2. Ajoute le widget Épure (taille grande) sur l'écran d'accueil.
3. Raccourcis › Automatisation › **+** › App › coche tes distractions › Est ouverte ›
   Exécuter immédiatement › action **Épure › Vérifier l'accès** › choisis ton groupe.

## Structure

```
App/        app SwiftUI (launcher, distractions, profil, exercices, action Raccourcis)
Shared/     modèles, catalogue d'apps, stockage partagé, logique de verrou
Widget/     widget WidgetKit
Config/     Info.plist et entitlements (générés par XcodeGen)
project.yml définition du projet (XcodeGen)
```

Cible : iOS 26+. Compilé avec Xcode 26 sur le runner `macos-26`.
