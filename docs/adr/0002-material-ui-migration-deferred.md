# ADR 0002 — Report de la migration vers `package:material_ui`

- **Statut** : Accepté
- **Date** : 2026-12-11
- **Portée** : outillage d'analyse (slice 0) ; aucun changement de comportement

---

## 1. Contexte

Flutter 3.47 a déprécié `package:flutter/material.dart` (et `GlobalMaterialLocalizations` / `GlobalCupertinoLocalizations` de `flutter_localizations`) au profit des paquets découplés `material_ui` et `cupertino_ui`. Avec Flutter 3.50.1, chaque import de `material.dart` produit un `info` `deprecated_member_use`, ce qui fait échouer `flutter analyze --fatal-infos` exigé par `06_CODING_RULES.md` (C1) et `scripts/verify.sh`.

Constats (2026-12-11) :
1. `material_ui` 1.12.0 n'est **pas un alias** : c'est une copie autonome de la bibliothèque Material (`lib/src/*`), dont les types (`ThemeData`, `TextTheme`, `MaterialApp`…) sont distincts de ceux de `flutter/material.dart`.
2. Les dépendances `google_fonts`, `shimmer`, `flutter_animate`, `lottie`… importent encore `flutter/material.dart` : un mélange des deux bibliothèques produirait des types incompatibles (ex. `GoogleFonts.poppinsTextTheme()` → `TextTheme` de l'ancienne bibliothèque).
3. `material_ui` exige Dart `^3.13.0` ; le projet est contraint à `^3.12.2`.
4. Le fichier généré `lib/l10n/app_localizations.dart` utilise les délégués dépréciés ; il n'est pas éditable à la main.

## 2. Options

| Option | Verdict |
| :--- | :--- |
| A. Migrer tout `lib/` vers `material_ui` dans la slice 0 | ❌ Hors périmètre (INV-12), incompatible avec les dépendances actuelles et la contrainte SDK. |
| B. `// ignore_for_file: deprecated_member_use` dans ~60 fichiers | ❌ Bruit, et masque aussi les autres dépréciations de ces fichiers. |
| **C. `analyzer.errors.deprecated_member_use: ignore` dans `analysis_options.yaml`** | ✅ **Retenu** : une ligne, documentée, réversible. |

## 3. Décision

- `analysis_options.yaml` ignore `deprecated_member_use` jusqu'à la migration.
- Les fichiers générés (`*.g.dart`, `lib/l10n/app_localizations*.dart`) sont exclus de l'analyse.
- La migration `material_ui` / `cupertino_ui` est inscrite au backlog de `07_IMPLEMENTATION_PLAN.md` ; elle se fera par `spec-evolve` lorsque le SDK du projet et les dépendances principales l'autoriseront.

## 4. Conséquences

- ➖ Les autres usages d'API dépréciées ne sont plus signalés par `verify` : à la reprise de la migration, retirer la ligne `ignore` et traiter toutes les dépréciations remontées.
- ➕ `verify` reste strict (`--fatal-infos --fatal-warnings`) pour tous les autres lints.
