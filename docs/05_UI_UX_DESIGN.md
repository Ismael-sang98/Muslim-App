# 05 — Design system & spécification UI/UX

> **Approche : codifier + harmoniser.** Les valeurs ci-dessous sont extraites du code v2.7.2 puis ramenées à des **échelles nommées**. Après la slice « Design tokens », **aucune couleur, taille de police, rayon, espacement ou durée littérale** n'est autorisée hors de `lib/core/theme/` (exceptions listées §1.8). Les changements visuels induits par l'harmonisation sont volontairement **légers** (± 2–4 px) ; seul le **thème clair** (DEF-23) change visiblement.
>
> Fichiers cibles : `core/theme/app_colors.dart`, `app_typography.dart`, `app_spacing.dart` (espacements + rayons), `app_motion.dart` (existant), `app_theme.dart` (ThemeData clair/sombre), `ThemeExtension<AppPalette>` pour les couleurs non Material.

---

## 1. Design tokens

### 1.1 Couleurs de marque (identiques dans les deux thèmes)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `brandGreen` | `#2EA85D` | Accent principal, anneaux, icônes actives sur fond clair (≥ 3:1 graphique uniquement) |
| `brandGreenStrong` | `#1F7A44` | Boutons pleins (texte blanc 5,35:1), texte vert sur fond blanc |
| `brandGreenLight` | `#56BC7C` | Accents secondaires sur fond sombre (6,53:1 sur `#0C2A19`) |
| `brandGreenDark` | `#124225` | Barre de navigation, sheets de sélection, app bar |
| `brandGreenDeep` | `#0C2A19` | Base du fond sombre, nav en thème sombre |
| `accentOrange` | `#FF9000` | Prochaine prière, compte à rebours, onglet actif — **uniquement sur fond sombre** (6,79:1) |
| `accentOrangeOnLight` | `#A35700` | Même rôle sur fond clair (5,36:1 sur blanc) |
| `warningAmber` | `#B45309` | Bandeau alarmes exactes (texte blanc 5,02:1) |
| `danger` | `#EF5350` | Nord de la boussole, actions destructives |

### 1.2 Couleurs sémantiques par thème
| Token | Sombre | Clair |
| :--- | :--- | :--- |
| `backgroundBase` | `#0C2A19` | `#EEF5F0` |
| `backgroundGradient` | `#1A3025 → #0A1510` (haut → bas) | `#F4FAF6 → #E3EFE7` |
| `surface` (cartes opaques, sheets) | `#153624` | `#FFFFFF` |
| `surfaceGlassFill` | blanc 16 % (dégradé → 9,6 %) | `brandGreenLight` 16 % (dégradé → 7 %) — ADR 0005 §5 |
| `surfaceGlassBorder` | `#56BC7C` à 14 % (jamais blanc : un liseré blanc tranche sur le fond vert) | `#0C2A19` à 12 % |
| `textPrimary` | `#FFFFFF` (15,4:1) | `#1E1E1E` (15,0:1) |
| `textSecondary` | blanc 70 % ≈ `#B6BFBA` (8,2:1) | `#5F6B66` (5,0:1) |
| `textMuted` (≥ 14 px uniquement) | blanc 60 % ≈ `#9EAAA3` (6,4:1) | `#5F6B66` |
| `divider` | blanc 7 % | `#0C2A19` à 9 % |
| `accentNext` (prochaine prière) | `accentOrange` | `accentOrangeOnLight` |
| `accentPositive` | `brandGreenLight` | `brandGreenStrong` |
| `buttonFilledBg` / `buttonFilledFg` | `brandGreenStrong` / `#FFFFFF` | `brandGreenDark` / `#FFFFFF` (11,5:1) |
| `navBarBg` | `brandGreenDeep` | `brandGreenDark` (identité conservée) |
| `navIconActive` / `navIconInactive` | `accentOrange` / blanc 60 % | `accentOrange` / blanc 60 % (nav toujours sombre) |
| `passedPrayerOpacity` | 0,35 | 0,45 |
Les anciennes couleurs du thème sombre « GitHub » (`#0D1117`, `#161B22`, `#30363D`, `#8B949E`, `#E6EDF3`) et le gris `#D9D9D9` sont **supprimés** au profit de ce tableau.

### 1.3 Couleurs par prière (identiques dans les deux thèmes, usage graphique : icônes, pastilles)
`imsak #5E81F4` · `gunes #FF9000` · `ogle #00BCD4` · `ikindi #4CAF50` · `aksam #E91E63` · `yatsi #9C27B0`.
Couleurs de sections des Réglages : Apparence `#FF9000`, Langue `#00BCD4`, Localisation `#2EA85D`, Rappel `#0077FF`, Notifications `#9C27B0`, À propos `#56BC7C`.

### 1.4 `BlobBackground` (fond des écrans principaux)
| Blob | Sombre (couleur, opacité) | Clair (couleur, opacité) | Taille | Position |
| :--- | :--- | :--- | :---: | :--- |
| 1 | `brandGreen` 0,50 | `brandGreen` 0,18 | 380 | top −70, left −100 |
| 2 | `brandGreenLight` 0,42 | `brandGreenLight` 0,16 | 320 | top 170, right −80 |
| 3 | `brandGreenDark` 0,50 | `brandGreen` 0,10 | 400 | bottom −130, left −40 |
| 4 | `brandGreen` 0,30 | `brandGreenLight` 0,12 | 280 | bottom 40, left −90 |
Base = `backgroundBase` du thème ; dégradé radial stops 0 / 0,55 / 1 avec alpha × 1 / × 0,35 / 0.

### 1.5 Typographie
| Token | Police | Taille / graisse / interligne | Remplace (valeurs legacy) |
| :--- | :--- | :--- | :--- |
| `displayHero` | Space Grotesk | 96 / 600 / 1,0, letterSpacing −2, `FittedBox` interdit ⇒ `TextScaler` borné à 1,3 pour ce seul style | heure de la prochaine prière |
| `countdown` | Outfit | 36 / 500 / 1,1, chiffres tabulaires | 35 |
| `display` | Poppins | 32 / 700 / 1,2 | 30, 32, 36 |
| `headline` | Poppins | 24 / 600 / 1,25 | 23, 24, 25, 26 |
| `titleLarge` | Poppins | 20 / 600 / 1,3 | 20, 21, 22 |
| `title` | Poppins | 18 / 600 / 1,3 | 18 |
| `titleSmall` | Poppins | 16 / 500 / 1,35 | 16 |
| `bodyLarge` | Poppins | 15 / 400 / 1,5 | 15 |
| `body` | Poppins | 14 / 400 / 1,5 | 14 |
| `bodySmall` | Poppins | 13 / 400 / 1,45 | 13 |
| `label` | Poppins | 12 / 500 / 1,3 | 12 |
| `caption` | Poppins | 11 / 400 / 1,3, letterSpacing 0,3 | 10, 10,5, 11 |
| `overline` | Poppins | 11 / 500 / 1,2, letterSpacing 3, MAJUSCULES | « PROCHAINE PRIÈRE » |
| `arabicVerse` | ScheherazadeNew 400 | variable 16–40 (défaut 24) / interligne 2,0 | lecture Coran |
| `arabicCard` | ScheherazadeNew 400 | 23 / 2,0, max 4 lignes | verset du jour |
| `arabicTitle` | Lateef 300 | 24 / 1,4 | noms arabes des sourates |
| `compassNorth` / `compassCardinal` / `compassIntercardinal` / `compassMarker` | système 800 / 600 / 600 / — | 15 / 13 / 9 / 15 | lettres du cadran Qibla (N rouge `danger`), glyphe Kaaba |
`Teko` est supprimée (code mort). Taille minimale de texte : 11 px. Aucune police ne fixe `textScaleFactor` ; le texte suit l'échelle système (cf. §4).

### 1.6 Espacements (grille de 4 px)
| Token | px | Remplace |
| :--- | :---: | :--- |
| `space2` | 2 | 2 |
| `space4` | 4 | 3, 4 |
| `space6` | 6 | 6, 7 |
| `space8` | 8 | 8 |
| `space12` | 12 | 10, 12 |
| `space16` | 16 | 14, 16 |
| `space20` | 20 | 20 |
| `space24` | 24 | 24 |
| `space32` | 32 | 32 |
| `space40` | 40 | 40 |
| `space96` | 96 | 90 (dégagement sous la barre de navigation) |
Marge horizontale d'écran : `space16`. Espace entre cartes : `space12`. Espacement interne de carte : `space16`.

### 1.7 Rayons
| Token | px | Remplace | Usage |
| :--- | :---: | :--- | :--- |
| `radiusXs` | 4 | 2, 3, 4 | barres de progression, poignées |
| `radiusSm` | 8 | 6, 8, 10 | chips, badges |
| `radiusMd` | 12 | 12, 14, 15 | champs, boutons rectangulaires, tuiles de liste |
| `radiusLg` | 16 | 16, 18 | petites cartes, bouton Qibla |
| `radiusXl` | 20 | 20, 22 | cartes standard, `GlassCard` par défaut, groupes de réglages |
| `radius2xl` | 24 | 24, 25, 27,5 | grandes cartes (liste des prières), sheets (coins supérieurs) |
| `radiusPill` | 999 | 30, 32, 40 | boutons d'onboarding (h 56), boutons pilule |
| `radiusNavTop` | 32 | 50 | coins supérieurs de la barre de navigation |

### 1.8 Élévation & verre
| Token | Valeur |
| :--- | :--- |
| `glassBlurDefault` | sigma 18 |
| `glassBlurSubtle` | sigma 10 (liste des prières) |
| `shadowCard` | noir 20 %, blur 24, offset (0, 10) — sombre ; `#0C2A19` 6 %, blur 20, offset (0, 6) — clair (ADR 0005 §5) |
| `shadowNav` | `#40000000`, blur 4, offset (0, −3) |
| `glowQibla` | `brandGreen` alpha 0,15 ↔ 0,35, blur 40, spread 12, cycle `ambient` |
Exceptions autorisées aux littéraux : `Colors.transparent`, `Colors.black`/`Colors.white` **avec** `withValues(alpha:)` dans `core/theme/` uniquement ; couleurs natives Kotlin/XML (widgets, notifications) qui recopient ces tokens : `#2EA85D`, `#FF9000`, `#124225`, `#0A2A18`, `#B3FFFFFF`.

### 1.9 Mouvement (`AppMotion`, inchangé)
`fast 180 ms` · `standard 280 ms` · `page 300 ms` · `entrance 420 ms` · `scroll 450 ms` · `ambient 1800 ms` · courbes `easeOutCubic` (défaut), `easeInOutCubic` (emphase), `easeInCubic` (sortie) · `stagger(i) = min(i × 45, 270) ms` · transition de page : fondu + glissement x 0,035 · `fadeScale` 0,985 → 1 · entrée standard : fondu 420 ms + slide ±0,08.
**Réduction des animations** : si `MediaQuery.disableAnimationsOf(context)` est vrai, toutes les durées sont ramenées à 0 sauf le compte à rebours, et le halo Qibla devient statique.

### 1.10 Haptique
`mediumImpact` à l'entrée dans l'alignement Qibla ; `selectionClick` sur les bascules et changements d'onglet ; rien d'autre.

---

## 2. Composants réutilisables (`core/widgets/`)

| Composant | Spécification |
| :--- | :--- |
| `AppScaffold` (tous les écrans) | Suit le thème de l'utilisateur ; `safeArea: false` pour l'onboarding, qui gère ses marges. `LegacyScaffold`, `LegacyDarkTheme` et `UserThemeScope` sont supprimés (ADR 0003 §5). En clair, `surface` (dialogues, feuilles) est sauge `#E3EFE7`, jamais blanche ; le logo blanc est teinté `artworkTint` (`brandGreenStrong`) et la silhouette noire `silhouetteTint` (`brandGreenStrong` à 22 %). |
| `AppScaffold` | Remplace `GradientScaffold` : `BlobBackground` + `SafeArea`, `extendBody: true`, padding bas `space96` quand affiché dans `MainShell`. |
| `GlassCard` | Rayon `radiusXl`, blur `glassBlurDefault`, remplissage et bordure §1.2, ombre `shadowCard` ; paramètres optionnels `radius`, `blur`, `fillOpacity` limités aux tokens. |
| `PrimaryButton` | Hauteur 56, rayon `radiusPill` (onboarding) ou `radiusMd` (formulaire), `buttonFilledBg/Fg`, texte `titleSmall` ; état désactivé opacité 0,4 ; état chargement : spinner 20 px. |
| `SecondaryButton` | Contour 1,5 px `surfaceGlassBorder` (comme les cartes), même géométrie. |
| `SelectionSheet<T>` | Bottom sheet `DraggableScrollableSheet` (initial 0,75, min 0,5, max 0,95), fond `brandGreenDark` (les deux thèmes), coins `radius2xl`, champ de recherche (rayon `radiusMd`), liste filtrée insensible à la casse/diacritiques turcs. |
| `PrayerRow` | Hauteur 56, rayon `radius2xl`, marge `space12 × space4` ; états `passed` (opacité `passedPrayerOpacity`), `current` (fond `accentNext` 85 %, texte `#0C2A19`), `next` (bordure 1,5 px `accentNext`), `upcoming`. |
| `NextPrayerCard` | Carte **transparente** (aucun remplissage, flou ni ombre ; contour `surfaceGlassBorder`, rayon `radiusXl`) · `overline` + nom (`titleLarge`, `accentNext`) + heure (`displayHero`) + compte à rebours (`countdown`, `accentNext`, `RollingDigits`) · repliée : `PrayerRow` `upcoming` de la prière **qui suit** la prochaine (suffixe `prayerTomorrow` si elle tombe le lendemain) · dépliée : cette ligne s'efface et les 6 prières du jour apparaissent en cascade · poignée `showAllPrayers`/`hideAllPrayers` + chevron en bas. Carte entière tactile (`PressableScale`) ; un contrôleur pilote cascade et chevron ; repliée à chaque lancement, non persistée ; `Semantics(button, expanded)`, lignes en nœuds distincts ; changement de prière en fondu + zoom (ADR 0005 §5–§6). |
| `SectionHeader` | Icône 18 px + `overline`, tous deux dans la couleur d'accent du thème (`accentPositive`), identique pour toutes les sections (ADR 0004) ; marge haute `space24`. |
| `AppTopBar` | En-tête unique (ADR 0004). `AppTopBar.tab` : grand titre `headline` à gauche, sous-titre optionnel `bodySmall textSecondary`, actions à droite. `AppTopBar.page` : bouton retour (`tooltip` localisé), titre `title` à gauche, sous-titre optionnel, actions à droite (icônes 24 px, zone 48 × 48, `tooltip` localisé). Aucun titre en majuscules ni centré. |
| `SettingsTile` / `ToggleTile` | Hauteur min 56, icône pastille 36 px rayon `radiusMd` (couleur par prière §1.3 autorisée sur la pastille uniquement), titre `body`, sous-titre `bodySmall textSecondary`, `Switch` thème (même couleur pour toutes les lignes). |
| `StatusBanner` | Rayon `radiusMd`, padding `space12`, icône + texte `bodySmall` ; variantes `warning` (`warningAmber`), `offline` (`surfaceGlassFill` + icône cloud_off), `info`. |
| `EmptyState` / `ErrorState` | Icône 48 px `textMuted`, titre `title`, message `body textSecondary`, action optionnelle `SecondaryButton` ; message issu de `errorMessage(l10n, e)`. |
| `LoadingSkeleton` | `shimmer` : base `surfaceGlassFill`, highlight blanc 25 % (sombre) / `#E3EFE7` (clair), rayons identiques aux composants remplacés. |
| `FallbackBadge` | Chip `radiusSm`, `caption`, texte `collectionUnavailableInLang`. |
| `OfflineBadge` | Chip `radiusSm`, `caption`, texte `badgeOffline`, affiché quand `DataFreshness ≠ fresh` **et** dernière requête en échec. |
| `AppBottomNav` | Hauteur 64 + inset bas, coins `radiusNavTop`, fond `navBarBg`, ombre `shadowNav`, 4 icônes 26 px (zone tactile 72 × 64), **`Semantics(label, selected)` + `Tooltip` localisés** (`navHome`, `navQuran`, `navExplore`, `navSettings`), aucun libellé visible. |
| `SnackBar` (thème) | Flottant, marges `screenMargin`, rayon `radiusMd`, fond `navBarBg` (jamais blanc), texte `body` blanc, action `brandGreenLight` (`inverseSurface`/`inversePrimary` du `ColorScheme` alignés). |

---

## 3. Spécification écran par écran

| Écran | Layout (haut → bas) | États |
| :--- | :--- | :--- |
| `Onboarding` | **Splash** : logo (h 280) centré, silhouette `lg.png` en pied, `PrimaryButton` pilule « COMMENCER ». **Ville** : titre `headline`, `SecondaryButton` « Utiliser ma position » (spinner pendant la détection), 2 sélecteurs (province puis district, district désactivé tant que province nulle), `PrimaryButton` « Continuer ». **Chargement** : texte de bienvenue + `CircularProgressIndicator`. | Erreurs GPS en snackbar 3 s. |
| `PrayerHome` | `StatusBanner.warning` (alarmes exactes) · en-tête : date grégorienne (`bodySmall accentPositive`), date hégirienne (`body`), ville (`title`, alignée à droite sur la ligne de la date grégorienne, retour à la ligne sans troncature) + `OfflineBadge` dessous · `NextPrayerCard` dépliable contenant les 6 `PrayerRow` (ADR 0005) · bouton Qibla (`GlassCard` rayon `radiusLg`) · carte Verset du jour (arabe `arabicCard` + traduction `bodySmall` sans numéros de notes, 3 lignes). L'en-tête fixe se fond dans le contenu qui défile (dégradé de `space16`), sans coupure nette. Pull-to-refresh. Ordre fixé par ADR 0004, amendé par ADR 0005. | `Loading` = skeleton ; `PRAYER_NO_CITY`/`PRAYER_NO_DATA` = `ErrorState` ; `Loaded`. |
| `Qibla` | `AppTopBar.page` · avant la première demande de permission, écran d'explication (`EmptyState` icône boussole, `qiblaPermissionRationale`, `PrimaryButton` `qiblaPermissionContinue`) · badge d'état non interactif (pilule sans bordure ni ombre, `label` ; « Face à la Qibla » `accentPositive` / « Tournez votre téléphone » `textSecondary`) · cadran (`qiblaDialSize`) aux couleurs du thème (face = verre sur `backgroundBase`, graduations `textPrimary`, N `danger`, ligne et marqueur Kaaba `accentPositive`), seul le pivotement suit le capteur (calque `RepaintBoundary`), halo `glowQibla` en fondu si aligné (statique si animations désactivées) · cap `title` 1 décimale au format de la langue + `kaabaDirection` en `overline` · `StatusBanner.info` position approximative · pied `caption` « Kaaba • La Mecque · 21.42°N 39.82°E » (coordonnées tronquées). Le cadran est lu « Cap Qibla {x} degrés, {statut} » (`qiblaBearingSemantics`). | 7 états §2.4 de `03_APPFLOW`, chacun avec `ErrorState` + action. |
| `QuranHome` | `AppTopBar.tab` (actions Audio — casque —, Favoris — marque-pages) · champ de recherche (rayon `radiusMd`, remplissage verre, bordure accent au focus, bouton effacer) · carte « Reprendre » (`GlassCard` pressable : sourate, `verseLabel` localisé — DEF-08 —, nom arabe en accent, barre de progression animée) · choix segmenté Sourates / Cüz · liste des sourates (numéro dans un **losange** accent — `Hero` vers l'en-tête du lecteur —, nom latin `titleSmall`, sens `caption` **uniquement si l'API le fournit dans la langue de l'app** (`Surah.meaningIn`, jamais d'anglais sur un écran tr/fr), nom arabe `arabicTitle`, `versesCount` localisé) ou grille 3 colonnes de 30 cüz (tuiles verre, numéro `titleLarge` accent + sourate de début) · entrées en cascade (`AppMotion.stagger`, statiques si animations désactivées) · mode recherche : carte « aller directement » pour `S:V`, sourates filtrées, résultats API (repli hors ligne). | Skeleton, `ErrorState` (`QURAN_KEY_MISSING` ⇒ message dédié), `EmptyState` « aucun résultat ». |
| `SurahReader` | `AppTopBar.page` (nom latin + sens dans la langue de l'app en sous-titre, s'il existe ; actions : récitateur — icône de voix, `tooltip` `reciter` — et taille du texte « Aa » — `tooltip` `textSize`, ouvre un sheet avec aperçu Bismillah + traduction et A− / A+). Aucun bouton ne flotte au-dessus des versets (ADR 0004) · en-tête : losange 56 (atterrissage du `Hero`), nom arabe 2 × `arabicTitle`, sens, faits (`revelationMakkah`/`revelationMadinah` · `versesCount`), Bismillah centrée entre deux filets accent de même longueur (sauf sourates 1 et 9) · versets : losange numéro, marque-page si favori, bouton lecture (zone 48 × 48, `tooltip` `playVerse`), arabe `arabicVerse` aligné à droite, traduction `bodyLarge` (taille dérivée PRD §5.14) sans numéros de notes (`<sup>` retirés avec leur contenu) · appui long ⇒ sheet d'actions (favori, copier l'arabe, copier la traduction) · verset en cours de lecture surligné (`surfaceGlassFill` + bordure `accentPositive`, transition animée) · pied : sourate précédente / suivante (pilules) · mini-lecteur flottant (`PlayerSurface` : verre `navBarBg` flouté sur le contenu, dégradé éclairé par le haut, filet blanc 10 %, rayon `radiusXl`, glisse depuis le bas) : une ligne — disque lecture/pause `brandGreenLight` (glyphes en fondu), sourate + égaliseur 3 barres (anime pendant la lecture, figé en pause ou animations désactivées) + « Ayet n · m:ss / m:ss » en chiffres tabulaires (touchable : ramène au verset), précédent, suivant, fermer — puis piste fine (3 dp, pouce 4 dp qui grossit à 8 dp pendant le glissement). | Loading, erreur, lecture. |
| `QuranFavorites` | `AppTopBar.page` · liste de `GlassCard` : marque-page + référence `verseLabel` (accent), arabe `arabicCard` (3 lignes), traduction de `lang` du favori (DEF-06, 3 lignes), bouton supprimer (`tooltip` `removeFromFavorites`) ⇒ snackbar `removedFromFavorites` avec action `undo` (restaure à la même position). | Vide (`EmptyState` : `noFavoritesYet` + `favoritesHint`). |
| `QuranAudio` | `AppTopBar.page` (titre `quranAudio`, sous-titre `fullSurahRecitation`, action Téléchargements — `tooltip` `manageDownloads`) · sélecteur de récitateur (`GlassCard` pressable : tuile icône de voix, libellé `reciter` + nom, ouvre un sheet listant les récitateurs) · carte « Reprendre l'écoute » (`GlassCard` pressable, symétrique de la carte « Reprendre » de lecture : casque, sourate · récitateur, barre de progression animée, temps `m:ss / m:ss` tabulaires ; repliée — `AnimatedSize` — pendant la lecture) · recherche (`surahSearchHint` : nom ou numéro de sourate) · liste des 114 sourates (lignes de 72 dp, entrées en cascade) : losange numéro, nom latin (accent si en cours), état secondaire en icône 14 dp + légende (`availableOffline` hors ligne, `audioUnavailable` indisponible, sinon taille du fichier), nom arabe, disque lecture/pause (glyphes en fondu) — **la ligne entière est l'unique action (lecture)** ; sourate en cours teintée accent (transition animée) ; appui long sur une sourate téléchargée ⇒ dialogue de suppression · lecteur flottant (même `PlayerSurface` que le mini-lecteur du `SurahReader`, glisse depuis le bas) : vignette 48 dp au nom arabe de la sourate (accent), sourate + égaliseur et récitateur (touchable : ramène la liste à la sourate), fermer ; piste fine avec temps écoulé / total alignés sur ses extrémités (`h:mm:ss` au-delà d'une heure) ; précédent · disque 56 · suivant. | Skeleton, `ErrorState` (réessayer), récitateurs indisponibles ⇒ ligne compacte « erreur de connexion · réessayer ». Hors ligne : seules les sourates téléchargées sont actives (lignes atténuées). |
| `QuranDownloads` | `AppTopBar.page` (titre + récitateur) · carte verre : sourates hors ligne + espace utilisé, bascule Wi-Fi uniquement (gelée pendant une file) · carte d'état de la file (entre/sort en fondu-échelle ; icône d'état animée ; progression lissée entre deux lectures natives ; pause/reprise, annuler / fermer) · filtres (`SegmentedChoice` tout / téléchargé / non téléchargé) · liste à hauteur fixe : pastille de sélection animée, ou épingle hors ligne / horloge « en file d'attente » / anneau de progression ; supprimer par ligne · barre d'action **toujours visible** en bas, surface verre vert profond des lecteurs (résumé de sélection + taille ; sélectionner visibles ↔ tout désélectionner, tout supprimer, télécharger — désactivé sans sélection ou pendant une file). Animations via `AppMotion` (nulles si animations désactivées). | `noWifi`, `insufficientStorage`, `DOWNLOAD_CONFLICT` en snackbar. |
| `Hub` | `AppTopBar.tab` (sous-titre : date complète localisée) · 2 tuiles `GlassCard` pressables de même hauteur (disque d'icône teinté, titre `titleSmall`, description 2 lignes ; Calendrier `accentNext`, Hadiths `accentPositive`) en grille 2 colonnes · entrées en cascade (`EntranceReveal`) · carte Hadith du jour (recueil, numéro, extrait 4 lignes aligné à gauche, grade). | Hadith du jour : skeleton / masqué en cas d'erreur. |
| `Calendar` | `AppTopBar.page` · `GlassCard` ajustée au mois (lignes de 52 à 64 px selon la hauteur ; défile en paysage) · en-tête mois (titre en fondu glissé, mois hégiriens couverts dessous en `caption` `accentPositive`, ADR 0006) + flèches à infobulle `previousMonth` / `nextMonth`, appuis rapides cumulés · ligne des jours (lundi en premier ; vendredi en `accentPositive` gras, jamais en `accentNext`) · grille 6 × 7 ; chaque case : jour grégorien puis jour hégirien en `caption` `textSecondary` (le 1ᵉʳ d'un mois hégirien : « 1 » + mois abrégé `hijriMonthShort` en `accentPositive` gras ; source PRD §5.15), lue « 12, 3 Recep 1448 » ; aujourd'hui = anneau `accentNext` autour des deux lignes et chiffre `accentNext` gras (seul usage de l'orange) ; jours avec données = texte `textPrimary`, sans données = `textMuted` non cliquables · sheet `DayDetail` ajusté au contenu (`fitContent`, ≤ 85 % de l'écran : date complète localisée, hégirien `accentPositive`, 6 `PrayerRow` avec icônes Material teintées de la couleur de chaque prière, aucun emoji ni bitmap). | — |
| `HadithHome` | `AppTopBar.page` (sous-titre : recueil ou « Favoris » ; actions taille du texte, bascule favoris) · recherche · chips de recueils (scroll horizontal, puce choisie ramenée au centre, marque « EN » si le recueil manque dans la langue) · `FallbackBadge` · bandeau « Reprendre » · compteur + « Chapitres » · liste par sections (en-tête de section `label` `accentPositive`) de cartes verre : « Hadith n » `label`, grade (pastille contour), étoile favori, « ⋯ » (feuille : favori, copier, partager ; aussi par appui long), texte `body` 5 lignes aligné à gauche. En recherche, le chapitre s'affiche sur la carte ; en favoris, le recueil. Bascule recueil/favoris en fondu-glissé `AppMotion.standard`, entrée des cartes échelonnée (désactivées si `disableAnimations`). | Loading skeleton précédé, au premier téléchargement, d'un bloc de progression (« Téléchargement du recueil… 35 % », barre `accentPositive`, « Une seule fois : il restera disponible hors ligne. » ; sans pourcentage si la taille est inconnue — ADR 0008), `ErrorState` + Réessayer, vide (« Aucun résultat », favoris vides) ; pull-to-refresh en échec : l'édition reste affichée + snackbar. |
| `HadithDetail` | `AppTopBar.page` (recueil de la page, position « n / total », action taille du texte) · `PageView` (chaque page porte sa propre édition, DEF-05) · carte verre : numéro, grade, section, texte sélectionnable aligné à gauche (taille liste + 2, interligne 1,65) · barre d'actions (précédent, favori, copier, partager, suivant). | — |
| `Settings` | `AppTopBar.tab` (sous-titre : ville) · 6 sections (`SectionHeader` à couleur unique + `GlassCard` rayon `radiusXl`) : Apparence (3 options segmentées), Langue (3 drapeaux), Localisation (GPS, province, district), Rappel (10/20/30 segmentés), Notifications (6 `ToggleTile` avec heure du jour **réactive**, noms localisés — DEF-08), À propos. | — |
| `About` | `AppTopBar.page` · logo, nom « Muslim », version, source Diyanet, développeur, plateforme, liens GitHub/contact, pied de page localisé (DEF-08) ; valeurs alignées à droite, sur plusieurs lignes alignées à droite si besoin. | — |

**Widgets natifs** (XML, hors Flutter, ADR 0007) : suivent le mode du système via `values/` et `values-night/` (`widget_*` dans `colors.xml`). Sombre : dégradé `#124225 → #0A2A18` à 315°, texte `#FFFFFF`, secondaire `#B3FFFFFF`, prochaine prière `#FF9000`. Clair : dégradé menthe `#E6F2EA → #D3E7DA` (jamais blanc), texte `#1E1E1E`, secondaire `#4E5954`, accent `#186A3A`, prochaine prière `#8C4A00` (un cran plus foncés que la palette de l’app pour tenir 4,5:1 sur `#D3E7DA`). Coins `system_app_widget_background_radius` (Android 12+) sinon 22 dp, contour 1 dp vert à 20 %. 2×2 : icône mosquée + ville, compte à rebours `Chronometer` 34 sp gras tabulaire, « {prière} · {heure} », frise de 6 points (passé = vert plein, prochaine = anneau orange, à venir = anneau discret) ; à partir de 250 dp de large (Android 12+), variante `next_prayer_widget_wide` : compte à rebours 42 sp, « {prière} · {heure} » aligné à droite, frise sur toute la largeur avec le nom de chaque prière sous son point. 3×3 : date + ville, 6 lignes avec point de frise, passées atténuées, prochaine en orange sur pastille neutre (`#17FFFFFF` en sombre, `#1A1F7A44` en clair : un orange translucide sur vert vire à l'olive).

---

## 4. Accessibilité & adaptation plateforme

| Règle | Exigence |
| :--- | :--- |
| A11Y-01 Contraste | Texte ≥ 4,5:1 (≥ 3:1 si ≥ 18 px ou ≥ 14 px gras) ; vérifié par les valeurs §1.2 ; l'orange `#FF9000` est interdit en texte sur fond clair. |
| A11Y-02 Cibles tactiles | ≥ 48 × 48 dp (Android) pour tout élément interactif, y compris les cases du calendrier et les boutons de verset. |
| A11Y-03 Lecteurs d'écran | Toute icône interactive a `Semantics(label:)` ou `tooltip:` localisé ; le compte à rebours expose un libellé agrégé mis à jour au plus **une fois par minute** (`liveRegion` évité chaque seconde) ; le cadran Qibla expose « Cap Qibla {x}°, {aligné/tourner} ». |
| A11Y-04 Texte agrandi | Supporter `TextScaler` jusqu'à 2,0 sans débordement (sauf `displayHero` borné à 1,3) ; `TextOverflow.ellipsis` interdit sur les noms de prière et les horaires. |
| A11Y-05 Couleur non exclusive | La prochaine prière est signalée par la couleur **et** la bordure ; l'alignement Qibla par la couleur **et** le badge texte **et** l'haptique. |
| A11Y-06 Arabe | `TextDirection.rtl` explicite pour tout texte arabe ; le reste de l'UI reste LTR (tr/en/fr). |
| A11Y-07 Animations | Respect de `disableAnimations` (§1.9). |
| PLAT-01 Zones sûres | `SafeArea` haut ; nav en bas ajoute `MediaQuery.paddingOf(context).bottom`. |
| PLAT-02 Orientation | Aucune orientation n'est verrouillée (état actuel, à conserver). Le paysage doit rester **utilisable** : les écrans défilent verticalement sans débordement et le cadran Qibla prend `min(45 % de la hauteur, largeur − marges)`, borné [180, 320] (PRD M6.4). Aucune mise en page paysage dédiée n'est requise. |
| PLAT-03 Largeur | Contenu centré avec largeur max 600 dp sur tablette (cartes et listes). |
| PLAT-04 Clavier | Le champ de recherche ferme le clavier au scroll (`keyboardDismissBehavior: onDrag`). |
