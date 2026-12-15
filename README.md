# Atchoum

App iOS pour les personnes allergiques au pollen, au design inspiré de l'app Météo d'iOS 26 (Liquid Glass).
SwiftUI, Swift 6, iOS 26+, sans dépendance externe. Français et anglais.

![Les écrans d'Atchoum : onboarding, Aujourd'hui à Paris, Marseille et Lyon, journal, réglages, version anglaise, saisie des symptômes et données réelles](Portfolio/atchoum-planche.png)

## Démo

<a href="Portfolio/atchoum-demo-web.mp4">
  <img src="Portfolio/atchoum-demo-poster.png" alt="Lire la vidéo de démo d'Atchoum (49 s)" width="300">
</a>

[▶ Voir la vidéo de démo (49 s)](Portfolio/atchoum-demo-web.mp4) : l'écran Aujourd'hui, la fiche d'un pollen,
puis le journal et son calendrier.

## Lancer le projet

Prérequis : Xcode 26 ou plus récent, et [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
./run.sh            # génère le projet, compile et lance l'app sur le simulateur démarré
```

Ou bien `xcodegen generate`, puis ouvrir `Atchoum.xcodeproj` dans Xcode.
Le `.xcodeproj` est généré à partir de `project.yml` : modifiez `project.yml`, jamais le projet directement.

### Tests

```bash
xcodebuild test -project Atchoum.xcodeproj -scheme Atchoum -destination 'platform=iOS Simulator,name=<votre simulateur>'
```

22 tests (Swift Testing) : générateur de données (seuils, saisons, régions, météo, courbe horaire), lecture des réponses Open-Meteo sur de vraies données d’avril 2026 (`Tests/Fixtures`), conseils du jour, statistiques du journal, ville la plus proche et compatibilité des anciens réglages.

### Captures pour le portfolio

```bash
scripts/screenshots.sh                                                   # 9 captures dans Portfolio/
swift scripts/contact-sheet.swift Portfolio Portfolio/atchoum-planche.png # planche de présentation
```

`Portfolio/` contient aussi une vidéo de démo de 49 s (`atchoum-demo.mp4`, et `atchoum-demo-web.mp4` en 960×540 pour le web).

En build Debug, des arguments de lancement permettent d'afficher un scénario précis sans toucher aux réglages
(ils ne sont jamais enregistrés) : `-demoCity marseille`, `-demoSeason lateWinter`, `-demoAllergens cypress,olive`,
`-demoTab journal`, `-demoOnboarding YES`, `-demoSource openMeteo`, `-demoLogSymptoms YES`, `-demoExportPDF YES` (écrit le rapport PDF
dans le dossier Documents de l'app).

## Ma position

Dans Réglages › Ville (ou à l'onboarding), « Ma position » localise l'utilisateur une fois à chaque ouverture
(CoreLocation) et nomme le lieu avec le géocodage inverse de MapKit (iOS 26). En mode Open-Meteo, les prévisions
sont celles des coordonnées exactes ; en mode simulé, le profil pollinique vient de la ville connue la plus proche.
Pour tester : `xcrun simctl location booted set 45.764,4.836` puis `-demoCity current`.

## Siri et Raccourcis

Deux App Intents, disponibles sans configuration dans Siri, Spotlight et l'app Raccourcis :
- « Quel est le niveau de pollen dans Atchoum ? » : réponse vocale et carte récapitulative ;
- « Noter mes symptômes dans Atchoum » : ouvre le journal sur la saisie du jour.

Les phrases existent en français et en anglais (`Atchoum/AppShortcuts.xcstrings`). L'app Raccourcis n'est pas
disponible sur le simulateur utilisé : le second raccourci a été vérifié via `-demoLogSymptoms YES`, le premier
reste à essayer sur un iPhone.

## Export pour l'allergologue

Dans le Journal, le bouton de partage génère un PDF A4 des 30 derniers jours : chiffres clés, graphique
symptômes / pollen et tableau jour par jour (exemple : `Portfolio/atchoum-journal-exemple.pdf`).

## Organisation

| Dossier | Contenu |
|---|---|
| `Shared/` | Code commun à l'app et au widget : modèles, données fictives, couleurs, traductions |
| `Atchoum/` | L'app : écrans Aujourd'hui, Journal, Onboarding, Réglages, notifications |
| `AtchoumWidget/` | Widgets écran d'accueil (petit, moyen) et écran verrouillé |

## Données

Les niveaux de pollen sont **simulés** par `MockPollenProvider` : ils suivent les vraies saisons
(arbres au printemps, graminées en été, ambroisie à la fin de l'été), varient selon la ville et la météo,
et donnent toujours le même résultat pour une date et une ville données.
Par défaut, l'app simule le printemps (Réglages › Démo › Saison simulée) pour avoir quelque chose à montrer toute l'année.

**Données réelles :** Réglages › Données › Source › Open-Meteo. `OpenMeteoPollenProvider` interroge l'API gratuite
d'Open-Meteo (modèle européen Copernicus CAMS, 4 jours, sans cyprès) et la météo du même service.
Il récupère aussi les 14 jours passés, pour que le journal compare les symptômes au pollen réellement mesuré.
Sans réseau, l'app affiche les données simulées et le signale. Source citée dans l'app (licence CC BY 4.0).

Pour ajouter une autre source (Google Pollen…), il suffit d'implémenter le protocole `PollenProvider`.

Atchoum ne remplace pas l'avis d'un médecin.
