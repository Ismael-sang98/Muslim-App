# ADR 0003 — Thème clair activé écran par écran

- **Statut** : Accepté
- **Date** : 2026-12-11
- **Portée** : slice 2 (design system) et chaque slice qui migre un écran (3 à 11) ; DEF-23

---

## 1. Contexte

La slice 2 livre les tokens de `05_UI_UX_DESIGN.md` §1, un `ThemeData` clair réel (DEF-23) et un `BlobBackground` qui suit le thème. Or les écrans existants portent environ 360 couleurs codées en dur (`Colors.white`, `Color(0x…)`), dont 154 dans le Coran, 55 dans les Hadiths et 54 dans les Réglages. Ils ne passeront aux tokens qu'au moment où leur slice les migre (3 à 11).

Activer un fond clair partout dès la slice 2 rendrait illisible le texte blanc de ces écrans en mode clair jusqu'à leur migration. Le plan exigeait pourtant une « recette visuelle clair/sombre sur les 4 onglets » dès la slice 2.

## 2. Options

| Option | Verdict |
| :--- | :--- |
| **A. Bascule écran par écran** : les écrans non migrés restent rendus en thème sombre quel que soit le mode ; chacun passe au thème réel lorsque sa slice le migre. | ✅ **Retenu** |
| B. Migrer dès la slice 2 les couleurs des 4 onglets (≈ 250 occurrences). | ❌ Empiète sur les slices 3, 6, 7 et 11, slice 2 démesurée. |
| C. Thème clair partout, illisible temporairement. | ❌ Régression visible pour les utilisateurs du mode clair (INV-12). |

## 3. Décision

1. `AppTheme.lightTheme` et `AppTheme.darkTheme` sont reconstruits sur les tokens, avec l'extension `AppPalette`. La palette sombre « GitHub » est supprimée.
2. `NamazVaktiApp` installe, via `MaterialApp.builder`, `UserThemeScope` (le thème choisi par l'utilisateur) puis `LegacyDarkTheme` (`AppTheme.darkTheme`) autour du navigateur. Tout écran non migré est donc rendu en sombre, y compris quand il lit `Theme.of(context)` depuis son propre contexte, ainsi que les dialogues et sheets qu'il ouvre. `LegacyScaffold` remplace `GradientScaffold` pour ces écrans.
3. Un écran **migré** utilise `AppScaffold`, qui réapplique `UserThemeScope.of(context)` : il suit le mode de l'utilisateur. Il lit `Theme`/`AppPalette` depuis un contexte situé **sous** `AppScaffold` (widget enfant ou `Builder`), jamais depuis son propre contexte de build. La slice qui migre un écran remplace `LegacyScaffold` par `AppScaffold` et ajoute le fichier à `scripts/migrated_paths.txt`.
4. La barre de navigation lit la palette de l'utilisateur (`navBarBg` : `brandGreenDeep` en sombre, `brandGreenDark` en clair, `05` §1.2).
5. La recette visuelle de la slice 2 porte sur le shell (barre de navigation), les composants partagés (`test/core/widgets/` en clair et en sombre) et l'absence de régression des 4 onglets dans les deux modes. La recette « clair » de chaque écran se fait dans la slice qui le migre.

## 4. Conséquences

- En mode clair, les écrans non migrés gardent leur apparence sombre. C'était déjà le cas visuellement, puisque `BlobBackground` imposait un fond vert foncé (DEF-23). Les dialogues et sheets ouverts depuis ces écrans héritent du thème sombre.
- DEF-23 n'est entièrement corrigé qu'à la fin de la slice 11 ; chaque slice de migration en corrige la part de son écran.
- `LegacyScaffold`, `LegacyDarkTheme` et `UserThemeScope` sont supprimés à la slice finale, quand plus aucun écran ne les utilise ; `MaterialApp` applique alors directement le thème choisi.
- Effet constaté, antérieur à cette décision : en mode clair, les icônes de la barre d'état sont sombres sur le fond vert des écrans non migrés. Il disparaît écran par écran avec la migration.

## 5. Suivi (slice finale, 2026-12-12)

- `scripts/migrated_paths.txt` est supprimé : les contrôles s'appliquent à tout `lib/` (`scripts/_checked_files.sh`, `06` §5).
- Retrait effectué le 2026-12-13 après aperçu validé sur le Pixel : l'onboarding passe sur `AppScaffold`, `LegacyScaffold`, `LegacyDarkTheme` et `UserThemeScope` sont supprimés, `MaterialApp` applique directement le thème choisi. Les `AlertDialog`, `SelectionSheet` et feuilles suivent le thème de l'utilisateur.
- En clair, `surface` passe de blanc à sauge `#E3EFE7` (contraste ≥ 4,5:1 pour tous les rôles de texte) ; le logo blanc et la silhouette noire de l'onboarding sont teintés en vert de la marque (`artworkTint`, `silhouetteTint`).
