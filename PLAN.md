# Atchoum : plan du projet

> **État au 22 octobre 2026 :** V1 terminée, plus cinq ajouts « hors V1 » : données réelles Open-Meteo, export PDF du journal,
> « Ma position », Siri et Raccourcis, tests (22). Voir le README pour le détail.
> Non vérifié à l'écran : widget de l'écran verrouillé, réponse vocale de Siri, affichage sur un iPhone classique
> (seul un simulateur « iPhone Duo » était disponible).

App iOS pour les personnes allergiques au pollen. Projet portfolio : on soigne d'abord le design.

## Décisions prises

| Sujet | Choix |
|---|---|
| Techno | SwiftUI natif, Swift 6 |
| Cible | iOS 26+, design Liquid Glass |
| Ambiance | Façon app Météo d'Apple : fond en dégradé qui change avec le niveau de pollen, cartes en verre |
| Données | Données fictives (mock) derrière une interface, pour brancher Open-Meteo plus tard sans réécrire l'app |
| Langues | Français + anglais (String Catalog, suit la langue de l'iPhone) |
| V1 | Prévisions, journal de symptômes, notifications, widget |

## Prérequis (bloquant)

Xcode n'est pas installé sur ce Mac : seuls les Command Line Tools sont présents.
1. Installer **Xcode 26** depuis l'App Store (environ 15 Go).
2. L'ouvrir une fois pour accepter la licence et installer le simulateur iOS.
3. Dans le Terminal : `sudo xcode-select -s /Applications/Xcode.app`

## Architecture

```
Atchoum/
├── project.yml                  # XcodeGen : génère le .xcodeproj
├── Atchoum/                     # App
│   ├── App/                     # AtchoumApp, RootView (TabView)
│   ├── Models/                  # Allergen, PollenLevel, PollenForecast, SymptomEntry (SwiftData)
│   ├── Services/                # PollenProvider (protocole), MockPollenProvider, NotificationScheduler
│   ├── Features/
│   │   ├── Today/               # Écran principal
│   │   ├── Journal/             # Saisie + historique + graphiques
│   │   ├── Onboarding/
│   │   └── Settings/
│   ├── DesignSystem/            # Couleurs par niveau, dégradés, composants verre, typo
│   └── Resources/               # Localizable.xcstrings, Assets
├── AtchoumWidget/               # Extension WidgetKit
└── Shared/                      # Code partagé app + widget (App Group)
```

- **État** : `@Observable` + SwiftData pour le journal.
- **Données** : `protocol PollenProvider { func forecast(for: Location) async throws -> PollenForecast }`. Le mock génère des valeurs réalistes et stables (même résultat pour une date et une ville données), avec un vrai cycle saisonnier : arbres en février-avril, graminées en mai-juillet, ambroisie en août-septembre.
- **Widget** : lit la dernière prévision via un App Group partagé.
- **Notifications** : locales (pas de serveur), programmées chaque jour à l'heure choisie si un de tes allergènes dépasse ton seuil.

## Écrans

### 1. Onboarding (3 pages)
Accueil animé → choix des allergènes (bouleau, aulne, cyprès, olivier, graminées, armoise, ambroisie) → heure des alertes, seuil et permission de notifications.

### 2. Aujourd'hui (onglet principal)
- Fond en dégradé plein écran selon le niveau global : vert → jaune → orange → rouge → violet.
- Grand chiffre de l'indice (SF Pro Rounded, transition `.numericText`), nom de la ville, libellé (« Élevé »).
- Bande horaire défilante (pics de pollen dans la journée).
- Cartes en verre par allergène suivi : icône, niveau, tendance ↑↓.
- Prévisions sur 7 jours façon Météo : barres de niveau en couleur.
- Carte conseils : « Aérez avant 8 h », « Rincez vos cheveux le soir »…
- Le titre se réduit au défilement, comme dans Météo.

### 3. Journal
- Bouton + qui ouvre une sheet de saisie rapide : nez, yeux, éternuements, respiration (note de 0 à 3 avec retour haptique), médicaments pris, note libre.
- Calendrier « heatmap » du mois.
- Graphique Swift Charts qui superpose symptômes et niveau de pollen pour voir le lien.

### 4. Réglages
Allergènes suivis, seuils, heure de notification, ville (mock : liste de villes françaises), relancer l'onboarding.

### Widgets
- **Petit** : indice + couleur + ville.
- **Moyen** : 3 allergènes + tendance sur 3 jours.
- **Écran verrouillé** : jauge circulaire + version rectangulaire.

## Design system

- Liquid Glass partout : `.glassEffect()`, tab bar flottante iOS 26, `GlassEffectContainer` pour les cartes.
- Couleurs par niveau, chacune définie en clair et en sombre.
- SF Symbols : `allergens`, `tree`, `leaf`, `camera.macro`, `wind`, `drop`…
- Animations : dégradé animé au changement de niveau, apparition progressive des cartes, `sensoryFeedback`.
- Accessibilité : Dynamic Type, VoiceOver sur tous les indices, contraste vérifié, Reduce Motion respecté.

## Étapes de réalisation

1. **Base du projet** : XcodeGen, cibles app + widget, App Group, String Catalog.
2. **Modèles + mock** : allergènes, niveaux, générateur saisonnier.
3. **Écran Aujourd'hui** : c'est l'écran vitrine, on le peaufine en premier.
4. **Journal** : SwiftData, sheet de saisie, calendrier, graphique.
5. **Onboarding + Réglages.**
6. **Notifications locales.**
7. **Widgets** (accueil + écran verrouillé).
8. **Finitions** : traduction EN, mode sombre, accessibilité, icône d'app.
9. **Portfolio** : captures d'écran et courte vidéo depuis le simulateur.

Après chaque étape : build et vérification dans le simulateur iOS, avec capture d'écran.

## Plus tard (hors V1)
Brancher Open-Meteo (gratuit, Europe), Apple Watch, géolocalisation réelle, export PDF du journal pour l'allergologue.

---

## Le prompt

À copier-coller pour lancer la construction (avec moi ou un autre assistant) :

```
Tu es un développeur iOS senior et un designer d'interface exigeant.
Construis « Atchoum », une app iOS native pour les personnes allergiques au pollen.

CONTRAINTES TECHNIQUES
- SwiftUI, Swift 6, iOS 26 minimum, aucune dépendance externe.
- Projet généré avec XcodeGen (project.yml) : une cible app + une extension WidgetKit,
  partage de données via un App Group.
- État avec @Observable, journal persisté avec SwiftData, graphiques avec Swift Charts.
- Données de pollen fictives derrière un protocole PollenProvider, pour pouvoir brancher
  Open-Meteo plus tard. Le mock doit être réaliste et stable : saisonnalité réelle
  (arbres fév-avr, graminées mai-juil, ambroisie août-sept), variations selon la météo
  simulée et l'heure, même résultat pour une date et une ville données.
- Localisation complète FR + EN via String Catalog.

DESIGN (priorité n°1, c'est un projet portfolio)
- Doit avoir l'air d'une app Apple propriétaire. Référence principale : l'app Météo d'iOS 26.
- Liquid Glass : .glassEffect(), GlassEffectContainer, tab bar flottante native.
- Fond plein écran en dégradé qui change selon le niveau de pollen global
  (vert, jaune, orange, rouge, violet), avec une transition animée.
- Typographie SF Pro / SF Pro Rounded pour les chiffres, transitions .numericText.
- SF Symbols uniquement, retours haptiques (sensoryFeedback), mode sombre soigné.
- Accessibilité : Dynamic Type, VoiceOver, Reduce Motion.

FONCTIONNALITÉS V1
1. Onboarding en 3 pages : accueil, choix des allergènes (bouleau, aulne, cyprès,
   olivier, graminées, armoise, ambroisie), heure et seuil des alertes + permission.
2. Onglet Aujourd'hui : indice global géant, ville, bande horaire, cartes en verre
   par allergène avec tendance, prévisions sur 7 jours façon Météo, carte de conseils.
3. Onglet Journal : saisie rapide des symptômes (nez, yeux, éternuements, respiration,
   de 0 à 3) + médicaments + note, calendrier heatmap mensuel, graphique qui croise
   symptômes et pollen.
4. Onglet Réglages : allergènes, seuils, heure de notification, ville.
5. Notifications locales quotidiennes si un allergène suivi dépasse le seuil.
6. Widgets : petit, moyen, et écran verrouillé (circulaire + rectangulaire).

MÉTHODE
- Avance étape par étape : base du projet → modèles/mock → Aujourd'hui → Journal →
  Onboarding/Réglages → Notifications → Widgets → finitions.
- Après chaque étape : build, lancement dans le simulateur iOS, capture d'écran,
  et correction de tout ce qui ne ressemble pas à une app Apple.
- Fournis des #Preview SwiftUI pour chaque écran et composant.
```
