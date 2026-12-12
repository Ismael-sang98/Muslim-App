# AGENTS.md — Constitution du projet

**Muslim App** (`namaz_vakti`, applicationId `com.ismaeldev.muslim`) — application Android Flutter trilingue (TR/EN/FR) pour les musulmans de Turquie : horaires officiels Diyanet, notifications, widgets, Coran (texte, audio, hors ligne), hadiths, Qibla.

Ce fichier s'impose à **tout agent IA et tout développeur** (Claude Code, Cursor, Codex, Copilot…). En cas de conflit, l'ordre de priorité est : `AGENTS.md` > `docs/` > habitudes de l'agent.

---

## 1. Source unique de vérité (`docs/`)

| Fichier | Rôle |
| :--- | :--- |
| `docs/.spec-state.json` | Porte SpecForge (`READY_TO_CODE` requis pour coder hors `docs/`) |
| `docs/README.md` | Index |
| `docs/GLOSSARY.md` | Noms canoniques (EN) vs identifiants legacy persistés |
| `docs/01_PRD.md` | Invariants INV-01…12, modules M1…M14, formules §5, défauts DEF-01…23 |
| `docs/02_TRD_SPECIFICATION_TECHNIQUE.md` | Contrats API / MethodChannel / home_widget, repositories, TX-01…11, env |
| `docs/03_APPFLOW.md` | Écrans, machines à états, séquences |
| `docs/04_DATABASE_SCHEMA.md` | Hive : modèles, box, clés, migrations |
| `docs/05_UI_UX_DESIGN.md` | Tokens, composants, écrans, accessibilité |
| `docs/06_CODING_RULES.md` | Règles de code, structure, `verify.sh` |
| `docs/07_IMPLEMENTATION_PLAN.md` | Slices ordonnées avec cases à cocher |
| `docs/08_TESTING_STRATEGY.md` | Tests, fixtures, CI, recette manuelle |
| `docs/09_RBAC_PERMISSIONS.md` | Acteurs, permissions Android, isolation |
| `docs/ERROR_CATALOG.md` | `AppException`, codes, messages, récupération |
| `docs/PROD_CONFIG.md` | Durcissement avant release |
| `docs/adr/*.md` | Décisions d'architecture |

Toute exigence nouvelle ou modifiée passe d'abord par `spec-evolve` (ADR + mise à jour des docs), **jamais** directement par le code.

---

## 2. Les 12 commandements

1. **Diyanet fait foi, Istanbul est l'heure.** Aucun horaire calculé ou inventé ; fuseau `Europe/Istanbul` ; un cache valide n'est jamais écrasé par des données partielles (INV-01/02/03). L'app reste sur l'endpoint proxy **v1** (ADR 0001).
2. **Persistance immuable.** `typeId` Hive 0/1/2, index `@HiveField`, noms/clés de box, clés `home_widget`, MethodChannels, actions `com.ismaeldev.muslim.*`, ID de notification 999999 : intouchables sans ADR + migration.
3. **Typage strict, frontières validées.** Pas de `dynamic` hors décodeurs `data/` ; tout JSON est décodé et validé à la frontière ; `AppException` est la seule exception qui franchit `data/`.
4. **Couches respectées.** `presentation → application → domain ← data` ; aucune logique métier ni I/O dans un widget ; `MethodChannel` uniquement dans `core/platform/`.
5. **Riverpod 2 moderne.** `Notifier`/`AsyncNotifier`/`Provider` ; `StateNotifier`/`StateProvider` interdits dans le code touché.
6. **≤ 300 lignes par fichier**, `build` ≤ 60 lignes, sous-widgets extraits.
7. **Zéro chaîne visible en dur** (ARB tr/en/fr + `flutter gen-l10n`) et **zéro littéral de design** hors `core/theme/`.
8. **Concurrence maîtrisée.** Single-flight du chargement des horaires ; planificateur de notifications sérialisé et coalescent ; un seul propriétaire des contrôles média ; `mounted` vérifié après chaque `await`.
9. **Tests obligatoires.** 100 % des formules du PRD §5 et de la logique `domain/` ; un test `DEF-xx: …` par défaut corrigé ; fixtures et horloge figées.
10. **Slices séquentielles.** On exécute uniquement la prochaine slice non terminée de `07_IMPLEMENTATION_PLAN.md`, sans débordement de périmètre, en préservant le comportement (INV-12).
11. **`./scripts/verify.sh` vert** avant de cocher une case, de commiter ou de pousser. Aucun secret commité (`env/prod.json`, `android/key.properties`, `*.jks`).
12. **Compte rendu obligatoire** à la fin de chaque tâche (§4).

---

## 3. Protocole d'exécution (6 étapes)

1. **Specs** — relire la slice dans `07`, les sections du PRD/TRD/APPFLOW/05 qu'elle cite, et le glossaire.
2. **Validation & modèles** — types `domain/` immuables, décodeurs `data/`, codes d'erreur.
3. **Persistance** — repositories Hive/Dio ; compatibilité avec les données v2.7.2 ; codegen si nécessaire.
4. **Service / transactions** — fonctions pures + Notifiers appliquant les algorithmes TX-xx.
5. **Tests unitaires** — exemples numériques du PRD comme assertions ; tests `DEF-xx`.
6. **UI / wiring** — écrans découpés aux tokens du design system ; puis `./scripts/verify.sh`, cases cochées, compte rendu.

---

## 4. Compte rendu de fin de tâche (obligatoire)

```
✅ Fait        : <cases cochées, fichiers créés/modifiés, DEF corrigés>
🧪 Vérification : <résultat de ./scripts/verify.sh, nb de tests>
⏭️ Reste       : <cases restantes de la slice / prochaine slice>
📊 Progression : <slices terminées>/13 (<n> %)
⚠️ Points d'attention : <risques, recette manuelle à faire, décisions à valider>
```

---

## 5. Mémo opérationnel

### Commandes
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # après TOUTE modification d'un modèle Hive (@HiveField)
flutter gen-l10n                                            # après TOUTE modification de lib/l10n/*.arb
flutter run --dart-define-from-file=env/prod.json
./scripts/verify.sh                                         # porte qualité complète (à partir de la slice 0)
flutter test                                                # toute la suite
flutter test test/reliability_test.dart                     # un fichier
flutter test --plain-name "DEF-01"                          # un test par nom
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json
# Publier uniquement app-arm64-v8a-release.apk (versionCode 2000 + N, PROD_CONFIG DEP-01/03)
```
Les fichiers générés (`*.g.dart`, `lib/l10n/app_localizations*.dart`) **sont commités** ; la CI vérifie qu'ils sont à jour.

### Secret quran.com
- `env/prod.json` (gitignoré) copié depuis `env/example.json`, lu via `AppEnv` (`String.fromEnvironment('QURAN_API_KEY')`). Clé vide ⇒ Coran en ligne désactivé proprement (`QURAN_KEY_MISSING`).

### Architecture
- `app/` + `core/` + `features/<x>/{data,domain,application,presentation}` (ADR 0001 §4), en place sur tout `lib/` depuis la slice finale ; Riverpod 2 (`Notifier`/`AsyncNotifier`/`Provider`, aucun `StateNotifier`/`StateProvider`), Hive, Dio ; pas de routeur (`MaterialApp(home:)` + barre de navigation custom + `Navigator.push`).
- `check_file_size.sh`, `check_layers.sh`, `check_hardcoded_strings.sh` s'appliquent à tout `lib/` hors fichiers générés (`scripts/_checked_files.sh`) ; `analysis_options.yaml` active `strict-casts`.
- Onglets (`activeTabProvider`, `FadeIndexedStack` : onglets cachés montés, tickers suspendus) : **0 Accueil · 1 Coran · 2 Découvrir (Hub) · 3 Réglages**. Calendrier et Hadiths sont ouverts depuis le Hub par `Navigator.push`.

### Persistance (Hive)
- Adapters : `SettingsModel`=0, `HorairesJourModel`=1, `PrayerCacheModel`=2 (box `settings` clé `0`, `prayer_cache` clé `{villeId}_{YYYY-MM}`).
- Tout autre cache = JSON dans `Box<String>`/`LazyBox<String>` **sans adapter** (`quran_cache`, `quran_content_cache`, `hadith_cache`, `hadith_favorites`, `hadith_progress`) — modèle à suivre pour tout nouveau cache.
- `_hadithSchemaVersion` : à incrémenter quand la forme JSON du cache hadith change.

### Internationalisation
- ARB `lib/l10n/app_{tr,en,fr}.arb`, template `app_tr.arb` (métadonnées de placeholders).
- **Langue unifiée** : `settings.langue` pilote l'UI, le Coran, les hadiths, les notifications et les widgets ; `hadithLangue` est un miroir déprécié.
- Sans `BuildContext` : `lookupAppLocalizations(Locale(settings.langue))`.
- Noms partagés : `core/utils/localized_names.dart` (`prayerName`, `localizedMonth`, …).
- Premier lancement : langue de l'appareil si tr/en/fr, sinon `tr`.

### APIs
- Proxy Diyanet `GET https://api-diyanet-horaires.vercel.app/api/horaires/mensuel?ville={id}` (code : `/Users/pc/api-diyanet-horaires`) — réponse ≈ 400 lignes (hebdo + 30 jours + année), dédupliquée et validée côté app.
- quran.com v4 (`X-Auth-Token`), hadith-api via jsDelivr (`{edition}.min.json` puis repli `.json` ; `editionFor(lang, collection)`, `null` ⇒ repli anglais), GitHub Releases (mise à jour).

### Notifications
- Planifiées à l'avance (rappel + à l'heure par prière activée) en `Europe/Istanbul` ; notification persistante native (ID 999999) ; widgets natifs auto-rafraîchis.
- **Toute modification de langue, district, délai de rappel ou bascule de prière ⇒ replanification complète** (INV-07), ainsi qu'à chaque retour au premier plan.
