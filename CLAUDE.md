# CLAUDE.md

Instructions pour Claude Code dans ce dépôt. **La constitution complète est [`AGENTS.md`](./AGENTS.md)** : lis-la en entier avant toute tâche. La spécification vit dans [`docs/`](./docs/README.md).

**Muslim App** (`namaz_vakti`) — application Android Flutter trilingue (TR/EN/FR) pour les musulmans de Turquie : horaires officiels Diyanet, notifications, widgets, Coran, hadiths, Qibla.

## Porte SpecForge
- Lis `docs/.spec-state.json`. Si `status` vaut `IN_PROGRESS`, tu n'écris **que** dans `docs/` et dans les fichiers de gouvernance racine.
- Si `READY_TO_CODE` : exécute uniquement la **prochaine slice non terminée** de `docs/07_IMPLEMENTATION_PLAN.md` (skill `spec-slice`), selon le protocole en 6 étapes d'`AGENTS.md` §3.
- Nouvelle exigence ou changement de comportement ⇒ `spec-evolve` (ADR + docs) **avant** le code.

## Règles critiques (résumé d'AGENTS.md §2)
1. Diyanet fait foi, fuseau `Europe/Istanbul`, endpoint proxy **v1** ; un cache valide n'est jamais écrasé par du partiel.
2. Ne jamais changer `typeId` Hive 0/1/2, index `@HiveField`, noms/clés de box, clés `home_widget`, MethodChannels, actions `com.ismaeldev.muslim.*`.
3. Couches `presentation → application → domain ← data` ; `MethodChannel` seulement dans `core/platform/` ; logique métier jamais dans un widget.
4. Riverpod 2 : `Notifier`/`AsyncNotifier`/`Provider` ; pas de `StateNotifier`/`StateProvider` dans le code touché.
5. ≤ 300 lignes par fichier ; zéro chaîne visible en dur (ARB ×3 + `flutter gen-l10n`) ; zéro littéral de design hors `core/theme/`.
6. Tests : formules du PRD §5 et `domain/` à 100 % ; un test `DEF-xx: …` par défaut corrigé.
7. `./scripts/verify.sh` vert avant de cocher une case ou de commiter. Jamais de secret commité.
8. Termine chaque tâche par le compte rendu Fait / Vérification / Reste / Progression / Points d'attention (`AGENTS.md` §4).

## Secret quran.com
- `env/prod.json` (gitignoré, copié depuis `env/example.json`) + `--dart-define-from-file=env/prod.json`, lu par `AppEnv`. **Ne jamais le commiter.**
- Sans clé, l'app compile ; tout appel quran.com échoue sans réseau (`QuranKeyMissingException` / `QURAN_KEY_MISSING`).

## Commandes
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # après toute modification d'un modèle Hive
flutter gen-l10n                                            # après toute modification d'un ARB
flutter run --dart-define-from-file=env/prod.json
./scripts/verify.sh
flutter test --plain-name "DEF-01"
```

## Repères
- Onglets : **0 Accueil · 1 Coran · 2 Découvrir (Hub) · 3 Réglages** ; Calendrier et Hadiths s'ouvrent depuis le Hub.
- Langue unifiée `settings.langue` (UI + contenu + notifications + widgets) ; sans `BuildContext` : `lookupAppLocalizations`.
- Toute modification de langue, district, délai ou bascule de prière ⇒ replanification des notifications.
- Proxy Diyanet : code dans `/Users/pc/api-diyanet-horaires` (aucune modification prévue par la roadmap).
