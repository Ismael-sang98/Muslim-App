# ADR 0001 — Stack, architecture cible et stratégie de refactoring

- **Statut** : Accepté
- **Date** : 2026-12-11
- **Décideur** : Ismael Sanogo (mainteneur unique)
- **Portée** : application `namaz_vakti` v2.7.2+1 et sa dépendance proxy `api-diyanet-horaires` v2.1.0

---

## 1. Contexte & contraintes

1. Application Android Flutter **en production** (APK distribué via GitHub Releases), ~19 000 lignes Dart, 64 fichiers source.
2. Des utilisateurs ont déjà des données persistées en Hive (`typeId` 0/1/2, 7 box). **Aucune migration destructive n'est acceptable** (INV-08).
3. Dette technique mesurée : 10 fichiers > 700 lignes, logique métier dans les écrans, code mort, 23 défauts répertoriés (`01_PRD.md` §6).
4. Un seul développeur ; budget 0 € (Vercel free tier pour le proxy, CDN jsDelivr gratuit pour les hadiths, API quran.com gratuite avec clé).
5. Couverture **Turquie uniquement**, fuseau `Europe/Istanbul` (INV-02).
6. Le proxy Diyanet est maîtrisé (`/Users/pc/api-diyanet-horaires`) mais son endpoint v1 est consommé par des APK déjà publiés : **son contrat ne doit pas casser**.

## 2. Options considérées

### 2.1 Stack
| Option | Avantages | Inconvénients | Verdict |
| :--- | :--- | :--- | :--- |
| **A. Conserver Flutter + Riverpod 2 + Hive + Dio** | Zéro migration de données ; équipe déjà familière ; tests existants réutilisables. | Hive 2 n'est plus activement développé. | ✅ **Retenu** |
| B. Migrer Hive → Drift (SQLite) | Requêtes typées, migrations formelles. | Migration de données utilisateurs risquée ; aucun besoin relationnel réel (données majoritairement documents JSON). | ❌ |
| C. Riverpod 3 + `riverpod_generator` | API moderne, codegen. | Diff massif, risque de régression élevé pendant un refactoring déjà large. | ❌ (reporté, ADR futur) |

### 2.2 Architecture de code
| Option | Verdict |
| :--- | :--- |
| **Feature-first en couches** : `features/<x>/{data,domain,application,presentation}` | ✅ **Retenu** — direction des dépendances vérifiable, logique pure testable sans plugin. |
| Structure plate améliorée | ❌ — ne garantit pas l'extraction de la logique hors des écrans. |
| Clean Architecture stricte (use cases + interfaces partout) | ❌ — verbeux et sans bénéfice pour une app 100 % locale. |

### 2.3 Endpoint Diyanet
| Option | Verdict |
| :--- | :--- |
| **Rester sur `GET /api/horaires/mensuel` (v1)** | ✅ **Retenu** — la v1 agrège *hebdomadaire (7) + fenêtre glissante 30 jours + année civile complète* (≈ 403 lignes mesurées le 2026-12-11 pour `ville=9541`). L'année civile permet de mettre en cache **tous les mois complets restants**, base de la résilience hors ligne des widgets et des corrections DEF-02 / DEF-11. |
| Migrer vers `/api/v2/horaires/mensuel` | ❌ — ne renvoie que la fenêtre de 30 jours (perte de la couverture annuelle) et **n'est pas déployée** en production (HTTP 404 le 2026-12-11). |
| Nouvel endpoint v3 annuel validé côté serveur | ❌ pour cette roadmap — la validation côté app (`prayer_schedule_validator.dart`) suffit et est testée. |

### 2.4 Secret API quran.com
| Option | Verdict |
| :--- | :--- |
| **`--dart-define-from-file=env/<flavor>.json`** lu via `String.fromEnvironment('QURAN_API_KEY')` ; `env/*.json` gitignoré sauf `env/example.json` | ✅ **Retenu** — un clone neuf compile ; clé absente ⇒ fonctionnalités Coran en ligne désactivées proprement (erreur `QURAN_KEY_MISSING`). |
| Fichier `.dart` gitignoré + exemple | ❌ — fragile, oubli fréquent. |
| Relais par le proxy | ❌ pour cette roadmap — coût et charge serveur ; la clé reste extractible de l'APK, risque accepté et documenté dans `PROD_CONFIG.md`. |

## 3. Décision finale

| Couche | Choix verrouillé |
| :--- | :--- |
| Langage / SDK | Dart `^3.12.2`, Flutter stable (version consignée dans `pubspec.lock` + `.metadata`) |
| Plateforme | Android uniquement ; `compileSdk 36`, `minSdk`/`targetSdk` = valeurs Flutter par défaut ; Java/Kotlin 17 ; desugaring activé |
| État | `flutter_riverpod ^2.5.1` ; **tout code nouveau ou refactorisé utilise `Notifier` / `AsyncNotifier` / `Provider` / `FutureProvider` / `StreamProvider`** ; `StateNotifier` et `StateProvider` sont **interdits** dans le code touché |
| Persistance | `hive ^2.2.3` + `hive_flutter` ; nouveaux caches = `Box<String>` JSON sans adapter |
| HTTP | `dio ^5.4.3+1` ; un client par source ; timeouts explicites |
| Notifications | `flutter_local_notifications ^17.2.4` + `timezone` (Europe/Istanbul) + code natif Kotlin (notification persistante, widgets, WorkManager) |
| Audio | `just_audio` + `audio_service` |
| Widgets | `home_widget ^0.9.3` + `AppWidgetProvider` Kotlin |
| i18n | `flutter_localizations` + `gen-l10n` (ARB tr/en/fr, template `app_tr.arb`) |
| Tests | `flutter_test` + `mocktail` |
| Lint | `flutter_lints ^6.0.0` + règles projet (`06_CODING_RULES.md`) |
| Navigation | Pas de routeur : `MaterialApp(home:)` + barre de navigation custom + `Navigator.push` (inchangé) |
| Architecture | Feature-first en couches (§4) ; plafond **300 lignes / fichier** hors code généré |
| Proxy | Endpoint **v1** ; aucune slice de travail sur le proxy |

## 4. Structure cible

```
lib/
├── main.dart                      # composition root uniquement (≤ 80 lignes)
├── app/                           # MaterialApp, MainShell, bottom nav, bootstrap, error handlers
├── core/
│   ├── api/                       # ApiException, clients Dio partagés
│   ├── config/                    # AppEnv (dart-define), hadith_editions
│   ├── hive/                      # HiveService, modèles typeId 0/1/2 (+ .g.dart)
│   ├── platform/                  # wrappers MethodChannel (battery, persistent notif, downloads, widgets)
│   ├── notifications/             # NotificationService (orchestrateur) + planificateur pur
│   ├── theme/                     # AppColors, AppTypography, AppMotion, ThemeData
│   ├── utils/                     # fonctions pures (hijri, qibla, validator, localized_names)
│   └── widgets/                   # GlassCard, BlobBackground, états vides/erreur/chargement
└── features/<feature>/
    ├── data/                      # repositories (Hive/Dio/asset), DTO ↔ JSON
    ├── domain/                    # modèles immuables + fonctions pures (testées à 100 %)
    ├── application/               # providers Riverpod (Notifier/AsyncNotifier)
    └── presentation/
        ├── screens/               # un écran = un fichier ≤ 300 lignes
        └── widgets/               # sous-widgets extraits
```
Features : `prayer_times` (ex-`home`), `onboarding`, `settings`, `qibla`, `calendar`, `hub`, `quran_reading`, `quran_audio`, `quran_downloads`, `hadith`, `app_update`.

**Direction des dépendances** : `presentation → application → domain ← data` ; `domain` n'importe ni Flutter (hors `foundation` pour `@immutable`), ni Hive, ni Dio, ni Riverpod. Une feature n'importe une autre feature **que** via son dossier `application/` (providers publics) ou `domain/`.

## 5. Conséquences & invariants imposés

1. **Compatibilité persistante** : aucun changement de `typeId`, d'index `@HiveField`, de nom de box, de clé de box, de clé `home_widget`, de nom de MethodChannel, de préfixe d'action `com.ismaeldev.muslim.*`, ni de nom de canal de notification sans nouvel ADR.
2. **Refactoring à comportement constant** : chaque slice de découpage est précédée de tests de caractérisation sur la logique extraite (INV-12).
3. **Corrections de défauts** : seuls les défauts de gravité **Haute** et **Moyenne** du PRD §6 sont planifiés ; les **Basses** (DEF-07, 09, 11, 12, 13, 15, 17, 20 hors suppression de code mort, 21, 23) restent au backlog — exception : la suppression du code mort (DEF-20) est incluse car elle réduit le périmètre à refactoriser.
4. **Le comportement du proxy est figé** : l'app continue d'utiliser la v1 ; la v2 ne doit pas être adoptée sans nouvel ADR démontrant une couverture ≥ année civile.
5. `quran_config.dart` est supprimé au profit de `AppEnv` (dart-define) ; `CLAUDE.md`/`AGENTS.md` sont mis à jour en conséquence.
6. Une montée vers Riverpod 3 ou Drift fera l'objet d'un ADR distinct après la fin de la roadmap.
