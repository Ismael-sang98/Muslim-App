# 08 — Stratégie de tests

> Niveau retenu : **tests unitaires + tests de widgets ciblés**. Pas de golden tests ni d'`integration_test` sur appareil dans cette roadmap.

---

## 1. Pyramide & outillage

| Niveau | Part | Outils | Cible |
| :--- | :---: | :--- | :--- |
| Unitaire pur (`domain/`, `core/utils/`) | ~65 % | `flutter_test` (`test`, `group`, `expect`) | Formules du PRD §5, validations, machines à états, mapping d'erreurs |
| Unitaire `data/` (repositories) | ~20 % | `mocktail` (`MockDio`, fakes de canaux), Hive en répertoire temporaire (`Hive.init(tempDir)`) | Décodage, persistance, repli, cache-first, LRU |
| `application/` (Notifiers) | ~10 % | `ProviderContainer` + overrides de repositories et de `clockProvider` | Transitions d'état (03_APPFLOW §2), single-flight, coalescence TX-03 |
| Widgets | ~5 % | `WidgetTester`, `ProviderScope(overrides:)`, `MaterialApp` avec délégués l10n | `PrayerHome` (3 états), `Onboarding` (DEF-01), `AppBottomNav` (Semantics), `ErrorState` |

Exclus de l'automatisation (vérification manuelle documentée dans la PR) : notifications réellement délivrées, widgets natifs, WorkManager, lecture audio, boussole. Chaque slice qui les touche joint une **check-list de recette manuelle** (§6).

---

## 2. Zones de couverture obligatoires

| Zone | Exigence | Fichiers de test |
| :--- | :--- | :--- |
| Formules PRD §5.1 → §5.14 | **100 %** des formules, avec **les exemples numériques du PRD comme assertions** | `test/core/utils/*_test.dart`, `test/features/*/domain/*_test.dart` |
| Validation des horaires (§5.3) | Mois complet, mois courant partiel, mois invalide, doublons, mois suivant, réponse ≈ 403 lignes (fixture réelle) | `prayer_schedule_validator_test.dart` |
| Prochaine prière / compte à rebours (§5.6) | Avant imsak, entre deux prières, à la seconde exacte, après yatsi, dernier jour du mois, 31 décembre, lendemain absent | `next_prayer_test.dart` |
| Plan de notifications (TX-03/TX-04, §5.1) | IDs, bascules, délai 10/20/30, passé ignoré, fenêtre 30 jours franchissant un mois, ≤ 360 alarmes | `notification_plan_test.dart` |
| Coalescence du scheduler (DEF-03) | 3 demandes rapprochées ⇒ 2 exécutions, la dernière gagne, jamais deux concurrentes | `notification_scheduler_test.dart` |
| Machines à états 03_APPFLOW §2 | Chaque transition autorisée + au moins une transition interdite par machine | `*_notifier_test.dart` |
| Mapping d'erreurs | Chaque code `ERROR_CATALOG` produit par sa source (Dio type, statut HTTP 400/429/503/504/autres, FormatException, PlatformException) et chaque code a une clé ARB dans les 3 langues | `app_exception_mapping_test.dart`, `error_messages_test.dart` |
| Défauts corrigés | Un test `DEF-xx: …` par défaut corrigé, qui échoue sur le code avant correction | dans le fichier de la feature |
| Persistance | Compatibilité : lire un `SettingsModel`/`PrayerCacheModel` écrit par l'adapter legacy ; favoris legacy sans `lang` | `hive_compat_test.dart` |
| l10n | Les 3 ARB ont exactement le même jeu de clés et de placeholders | `arb_parity_test.dart` |

**Couverture mesurée** (`flutter test --coverage`, rapport, **pas de seuil bloquant en CI**) : objectif ≥ 90 % sur `domain/`, ≥ 80 % sur `data/` et `application/` ; `presentation/` non mesurée.

---

## 3. Fixtures & builders

```
test/
├── fixtures/
│   ├── diyanet_v1_9541_2026-12-11.json     # réponse réelle ≈ 403 lignes (hebdo + 30 j + année)
│   ├── diyanet_partial_month.json
│   ├── diyanet_invalid_times.json
│   ├── quran_chapters.json                  # 114 chapitres
│   ├── quran_surah_1.json, quran_surah_112.json
│   ├── quran_random_verse.json
│   ├── hadith_eng_nawawi_min.json           # édition réduite (≤ 50 hadiths) avec sections et grades
│   ├── github_release_latest.json
│   └── villes_turquie_subset.json           # 3 provinces dont İstanbul, avec (Merkez)
└── helpers/
    ├── builders.dart        # dailyTimes(date, {imsak: '06:43', …}), monthSchedule('2026-12', fromDay: 11), settings(...)
    ├── fake_clock.dart      # FixedClock(DateTime(2026, 12, 11, 11, 58, 30))
    ├── fake_channels.dart   # TestDefaultBinaryMessenger handlers pour les 3 MethodChannels
    ├── hive_test_env.dart   # setUp/tearDown d'un Hive temporaire avec adapters 0/1/2
    ├── mocks.dart           # MockDio, MockPrayerTimesRepository, …
    └── pump_app.dart        # pumpApp(tester, child, {overrides, locale, themeMode})
```
Règles : aucune fixture ne contient la clé API ; les dates de référence sont **figées** (`FixedClock`), jamais `DateTime.now()` ; un builder par modèle `domain/` avec valeurs par défaut valides.

---

## 4. Commandes

```bash
./scripts/verify.sh                                            # porte complète
flutter test                                                   # toute la suite
flutter test test/core/utils/prayer_schedule_validator_test.dart  # un fichier
flutter test --plain-name "DEF-01"                             # un test par nom
flutter test --coverage && genhtml coverage/lcov.info -o coverage/html   # rapport (lcov installé)
flutter test --test-randomize-ordering-seed random             # détection de dépendances d'ordre
```

---

## 5. CI (GitHub Actions — `.github/workflows/verify.yml`)

- Déclencheurs : `push` et `pull_request` sur toutes les branches.
- Runner `ubuntu-latest` ; `subosito/flutter-action@v2` avec `channel: stable` et `flutter-version` **épinglée** sur la version de `.metadata`/locale (3.50.1 au 2026-12-11).
- Étapes : checkout → setup Flutter (cache) → `./scripts/verify.sh` → upload `coverage/lcov.info` en artefact.
- Aucune clé, aucun keystore, aucun build release en CI. `env/example.json` suffit (clé vide ⇒ `QURAN_KEY_MISSING`, testé).

---

## 6. Recette manuelle par slice (modèle)

| Vérification | Appareil |
| :--- | :--- |
| Installation propre puis mise à jour par-dessus la v2.7.2 (données conservées : ville, favoris, téléchargements) | Android 14+ physique |
| Notification de rappel + à l'heure reçues (alarme exacte autorisée / refusée) | idem |
| Notification persistante : chronomètre, passage à la prière suivante, survie au redémarrage | idem |
| Widgets 2×2 et 3×3 : passage de prière, de minuit, sans ouvrir l'app | idem |
| Mode avion : accueil, sourate en cache, hadith en cache, audio téléchargé | idem |
| Thème clair / sombre / système, langues tr / en / fr, texte système à 200 % | émulateur |
