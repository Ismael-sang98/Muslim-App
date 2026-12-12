# 06 — Règles de code (Flutter / Dart)

> S'applique à **tout fichier créé ou modifié**. Un fichier legacy non encore refactorisé est toléré tant que sa slice n'est pas commencée ; dès qu'une slice le touche, il doit être rendu conforme **en entier**.

---

## 1. Les commandements

| # | Règle | Contrôle |
| :---: | :--- | :--- |
| C1 | **Typage strict.** `analysis_options.yaml` active `strict-inference` et `strict-raw-types` dès la slice 0, puis `strict-casts` à la slice finale. `dynamic` est interdit hors des fonctions de décodage JSON de `data/`, où il est immédiatement converti en type du `domain/`. | `flutter analyze --fatal-infos --fatal-warnings` |
| C2 | **Validation aux frontières.** Tout JSON (HTTP, Hive `Box<String>`, MethodChannel, asset) est décodé par une fonction `X? decodeX(Object? raw)` qui renvoie `null` (cache) ou lève `AppException` (réseau) en cas de forme invalide. Aucun `as Map<String, dynamic>` non protégé. | Revue + tests `data/` |
| C3 | **Plafond de 300 lignes par fichier** (hors `*.g.dart`, `app_localizations*.dart`). Une méthode `build` ≤ 60 lignes ; un widget privé > 80 lignes devient un fichier dans `presentation/widgets/`. Profondeur d'imbrication de widgets ≤ 6 dans un même `build`. | `scripts/check_file_size.sh` (dans `verify`) |
| C4 | **Direction des dépendances** : `presentation → application → domain ← data`. `domain/` n'importe ni `package:flutter/material.dart`, ni Hive, ni Dio, ni Riverpod, ni `dart:io`. `presentation/` n'importe jamais `data/`. | `scripts/check_layers.sh` (grep, dans `verify`) |
| C5 | **Logique métier hors des widgets.** Calculs d'horaires, formats, validations, tri, filtrage, comparaison de versions… vivent dans `domain/` (fonctions pures) ou `application/`. Un widget n'appelle ni Hive, ni Dio, ni MethodChannel. | Revue |
| C6 | **Riverpod 2.x moderne** : `Provider`, `FutureProvider`, `StreamProvider`, `Notifier`, `AsyncNotifier` (+ `.family`, `.autoDispose`). `StateNotifier`, `StateNotifierProvider`, `StateProvider`, `ChangeNotifierProvider` interdits dans le code touché. `ref.read` uniquement dans les callbacks ; `ref.watch` dans `build`. | grep dans `verify` (fichiers déjà migrés listés dans `scripts/riverpod_migrated.txt`) |
| C7 | **Immuabilité.** Modèles `domain/` : `@immutable`, champs `final`, constructeur `const`, `==`/`hashCode` (ou `Equatable`-like manuel), `copyWith` avec sentinelle pour les champs nullable (cf. DEF-01). États : `sealed class` + `switch` exhaustif **sans** `default:`/`_`. | Revue + analyse |
| C8 | **Glossaire.** Nouveaux identifiants en anglais selon `GLOSSARY.md`. Identifiants persistés legacy inchangés (INV-08). | Revue |
| C9 | **Zéro chaîne en dur visible.** Tout texte UI via `AppLocalizations` / `localized_names.dart` / `lookupAppLocalizations`. Nouvelle clé ⇒ ajoutée aux 3 ARB + `flutter gen-l10n`. | `scripts/check_hardcoded_strings.sh` (heuristique : `Text('` et `title: '` hors tests) |
| C10 | **Zéro littéral de design** hors `core/theme/` (couleurs, tailles, rayons, espacements, durées) — cf. `05_UI_UX_DESIGN.md` §1.8. | grep `Color(0x`, `BorderRadius.circular(<nombre>)`, `fontSize: <nombre>` hors `core/theme/` |
| C11 | **Async sûr.** Après chaque `await` dans un widget : `if (!context.mounted) return;` ; dans un Notifier : `if (!ref.mounted) return;` (ou équivalent via flag). Aucun `Future` ignoré sans `unawaited(...)` explicite et `catchError` journalisé. Tout `Timer`, `StreamSubscription`, `AnimationController`, `ScrollController`, `TextEditingController` est libéré dans `dispose`/`ref.onDispose`. | lints `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `use_build_context_synchronously` |
| C12 | **Pas de catch muet.** `catch (_) {}` interdit ; tout `catch` mappe vers `AppException` ou journalise (debug) avec le code `ERROR_CATALOG`. `rethrow` plutôt que `throw e`. | lint `empty_catches` + revue |
| C13 | **`const` partout où possible**, `key` sur les éléments de listes réordonnables, `ListView.builder` pour toute liste > 20 éléments. | lints `prefer_const_constructors`, `prefer_const_declarations` |
| C14 | **Tests obligatoires** pour toute fonction `domain/` et tout repository modifié (cf. `08_TESTING_STRATEGY.md`) ; un bug corrigé (`DEF-xx`) a un test de régression nommé `DEF-xx: …`. | `flutter test` |
| C15 | **`verify` vert avant toute case cochée** dans `07_IMPLEMENTATION_PLAN.md`. | `scripts/verify.sh` |

---

## 2. Structure canonique

```
lib/
├── main.dart                         # appelle bootstrap() puis runApp — ≤ 40 lignes
├── app/
│   ├── bootstrap.dart                # error handlers, tz, Hive, notifications, audio
│   ├── app.dart                      # NamazVaktiApp (MaterialApp, thèmes, locale)
│   ├── main_shell.dart               # IndexedStack sans ValueKey (DEF-10)
│   └── widgets/app_bottom_nav.dart
├── core/
│   ├── api/                          # app_exception.dart, error_messages.dart, dio_factory.dart
│   ├── config/                       # app_env.dart, hadith_editions.dart
│   ├── hive/                         # hive_service.dart, models/*.dart (+ .g.dart)
│   ├── notifications/                # notification_service.dart, notification_scheduler.dart, notification_plan.dart (pur)
│   ├── platform/                     # battery_channel.dart, persistent_notification_channel.dart, quran_download_channel.dart, home_widget_bridge.dart
│   ├── theme/                        # app_colors.dart, app_typography.dart, app_spacing.dart, app_motion.dart, app_theme.dart, app_palette.dart
│   ├── utils/                        # hijri_converter.dart, prayer_schedule_validator.dart, localized_names.dart, turkish_text.dart
│   └── widgets/                      # app_scaffold, glass_card, blob_background, primary_button, selection_sheet, status_banner, empty_state, error_state, loading_skeleton
└── features/
    ├── prayer_times/  {data, domain, application, presentation/{screens,widgets}}
    ├── onboarding/    {data, application, presentation}
    ├── settings/      {data, application, presentation}
    ├── qibla/         {domain, application, presentation}
    ├── calendar/      {application, presentation}
    ├── hub/           {presentation}
    ├── quran_reading/ {data, domain, application, presentation}
    ├── quran_audio/   {data, domain, application, presentation}
    ├── quran_downloads/ {data, domain, application, presentation}
    ├── hadith/        {data, domain, application, presentation}
    └── app_update/    {data, domain, application, presentation}
test/
├── fixtures/                         # JSON et builders (cf. 08)
├── helpers/                          # pump helpers, fakes, ProviderContainer factory
├── core/…  features/…                # miroir de lib/
android/app/src/main/kotlin/…         # inchangé sauf corrections ciblées
scripts/                              # verify.sh, check_file_size.sh, check_layers.sh, check_hardcoded_strings.sh
env/                                  # example.json (commité), prod.json (gitignoré)
```
Nommage des fichiers : `snake_case.dart` ; un type public principal par fichier, du même nom. Suffixes : `_screen`, `_sheet`, `_dialog`, `_tile`, `_card`, `_repository`, `_notifier`, `_providers`, `_state`.

---

## 3. Responsabilités des couches

| Couche | Contient | Interdit |
| :--- | :--- | :--- |
| `domain/` | Modèles immuables, enums, fonctions pures (calculs §5 du PRD), règles de validation, `sealed` states | I/O, Flutter widgets, Riverpod, `DateTime.now()` direct (injecter `now`/`Clock`) |
| `data/` | Repositories, DTO ↔ domaine, décodage JSON, accès Hive/Dio/assets/MethodChannel (via `core/platform`), traduction en `AppException` | Logique d'affichage, `BuildContext` |
| `application/` | Providers et Notifiers, orchestration (TX-xx), timers, écoute de connectivité, mapping état → UI state | Widgets, accès direct Hive/Dio (passe par `data/`) |
| `presentation/` | Écrans, widgets, sheets, dialogues ; lecture des providers ; mapping `AppException → errorMessage` | Calculs métier, I/O, `ref.read` dans `build` |
| `core/platform/` | Seul endroit qui instancie un `MethodChannel` ou appelle `HomeWidget` | Logique métier |

Le temps : toute logique dépendant de l'heure reçoit un `DateTime now` en paramètre ou un `Clock` injecté via `clockProvider` (défaut `DateTime.now`). Le fuseau métier est `Europe/Istanbul` (INV-02).

---

## 4. Erreurs, logs & sécurité

1. Exceptions : uniquement la hiérarchie `AppException` (`ERROR_CATALOG.md`) au-delà de `data/`.
2. Logs : `dart:developer` `log(message, name: '<Feature>')` encapsulé dans `AppLog.d/w/e` qui est un no-op en release. `print` et `debugPrint` interdits hors `AppLog`.
3. Ne jamais journaliser : `QURAN_API_KEY`, coordonnées GPS, texte de recherche, contenu de favoris, chemins absolus de fichiers.
4. Secrets : seulement via `--dart-define-from-file` (`AppEnv`) ou `android/key.properties`. Tout secret détecté dans un diff bloque le commit.
5. Réseau : un `Dio` par source, construit par `DioFactory` (timeouts du TRD §3), aucun intercepteur de log en release.

---

## 5. Git & vérification

| Règle | Détail |
| :--- | :--- |
| Branches | `main` protégée ; une branche par slice : `refactor/slice-<n>-<slug>` (ex. `refactor/slice-3-prayer-times`). |
| Commits | Conventional Commits en anglais : `feat:`, `fix(DEF-01):`, `refactor(prayer_times):`, `test:`, `docs:`, `chore:`, `ci:`. Un commit = un changement cohérent qui passe `verify`. |
| PR | Titre = slice ; description = cases cochées + défauts corrigés + captures avant/après si UI. |
| Codegen | Après toute modification `@HiveField`/modèle Hive : `dart run build_runner build --delete-conflicting-outputs`. Après toute modification ARB : `flutter gen-l10n`. Les fichiers générés **sont commités** ; la CI vérifie leur fraîcheur. |
| `verify` | `./scripts/verify.sh` — doit être vert avant de cocher une case et avant tout push. |

### `scripts/verify.sh` (contenu normatif)
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
if [ "${CI:-false}" = "true" ]; then   # en local, les fichiers régénérés sont simplement à commiter
  git diff --exit-code -- lib/l10n lib/core/hive/models || { echo "Generated files are stale: commit them."; exit 1; }
fi
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos --fatal-warnings
./scripts/check_file_size.sh
./scripts/check_layers.sh
./scripts/check_hardcoded_strings.sh
flutter test --test-randomize-ordering-seed random
```
`check_file_size.sh`, `check_layers.sh` et `check_hardcoded_strings.sh` s'appliquent à tout `lib/` sauf les fichiers générés (`*.g.dart`, `app_localizations*.dart`) ; la liste vient de `scripts/_checked_files.sh` (l'ancienne liste `migrated_paths.txt` a été supprimée à la slice finale).

---

## 6. Anti-patterns interdits

- `StateNotifier` / `StateProvider` dans du code touché ; `ref.read` dans `build`.
- `ValueKey(index)` sur un `IndexedStack` (DEF-10) ; `setState` après `await` sans `mounted`.
- `Hive.box(...)` appelé depuis un widget ou un Notifier (passer par un repository).
- `MethodChannel(...)` hors `core/platform/`.
- `catch (_) {}` ; `on Exception catch (e) { return null; }` sans journalisation.
- Chaîne visible codée en dur ; couleur/taille/rayon/durée littéral hors `core/theme/`.
- `copyWith` avec `??` pour un champ que l'on doit pouvoir remettre à `null`.
- `DateTime.now()` dans `domain/`.
- `Timer.periodic` sans annulation garantie ; polling permanent (DEF-15).
- `late` pour éviter une nullabilité réelle ; opérateur `!` sur une donnée externe.
- Toute modification d'un `typeId`, `@HiveField`, nom de box, clé persistée, canal natif, action Android, ID de notification réservé sans ADR.
