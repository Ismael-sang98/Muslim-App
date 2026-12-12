# 07 — Plan d'implémentation (vertical slices)

> 🚦 **Règle d'exécution : slices strictement séquentielles.** La slice `N+1` ne commence pas tant que la slice `N` n'a pas 100 % de ses cases cochées, `./scripts/verify.sh` vert, ses critères d'acceptation validés et sa recette manuelle (`08` §6) faite si elle touche notifications, widgets, audio, téléchargements ou boussole.
>
> 🔒 **INV-12** : chaque slice préserve le comportement documenté dans `01_PRD.md`, sauf les défauts `DEF-xx` qu'elle corrige explicitement (chacun avec un test `DEF-xx: …`).
>
> 🌗 **ADR 0003** : chaque slice qui migre un écran remplace `LegacyScaffold` par `AppScaffold` (thème clair réel pour cet écran) et fait sa recette visuelle en clair et en sombre.
>
> 🎨 **ADR 0004** : chaque slice qui migre un écran y applique le raffinement visuel de `05` §3 (en-tête `AppTopBar`, actions jamais posées sur le contenu, orange réservé au « maintenant », durées et courbes `AppMotion` uniquement, respect de `disableAnimations`) et joint une capture émulateur clair + sombre.
>
> Portée (ADR 0001 §5.3) : refactoring vers l'architecture cible, défauts de gravité **Haute/Moyenne**, suppression du code mort (DEF-20), vrai thème clair (DEF-23). Backlog hors roadmap : DEF-07, DEF-11, DEF-12, DEF-17, DEF-21.
>
> Légende des couches : **[V]** validation/DTO · **[DB]** persistance Hive · **[S]** service/domaine & transactions · **[T]** tests · **[W]** wiring providers/canaux · **[UI]** écrans/widgets · **[✓]** verify & acceptation.

---

## Slice 0 — Fondations, outillage & secrets
**Objectif** : porte `verify` opérationnelle, CI, clé API hors du code, code mort supprimé, base formatée.
- [x] [V] Créer `env/example.json` (`{"QURAN_API_KEY": "", "PRAYER_API_BASE_URL": "https://api-diyanet-horaires.vercel.app"}`) ; ajouter `env/*.json` + `!env/example.json` au `.gitignore`.
- [x] [S] Créer `core/config/app_env.dart` (`AppEnv.quranApiKey`, `hasQuranApiKey`, `prayerApiBaseUrl` via `String.fromEnvironment`) ; remplacer toutes les références à `QuranConfig` ; supprimer `lib/core/config/quran_config.dart` et sa ligne `.gitignore` (DEF-22).
- [x] [S] Supprimer le code mort DEF-20 : `progress_bar_widget.dart`, `countdown_timer_widget.dart`, `city_selector_widget.dart`, `language_selector_widget.dart`, `selectedMonthProvider`, `selectedDayProvider`, `fetchSurahAudioUrl`, `collectionAvailableForAnyLang`, `onRefresh` de `_HomeHeader`, `navigationBarTheme`, alias legacy d'`AppTheme`, bloc commenté de capsule, police `Teko`, `test/widget_test.dart`.
- [x] [W] `analysis_options.yaml` : `strict-inference: true`, `strict-raw-types: true` ; lints `unawaited_futures`, `discarded_futures`, `cancel_subscriptions`, `close_sinks`, `use_build_context_synchronously`, `empty_catches`, `prefer_const_constructors`, `prefer_const_declarations`, `avoid_dynamic_calls`, `always_declare_return_types`, `prefer_final_locals` ; corriger toutes les violations.
- [x] [W] `dart format lib test` sur tout le dépôt (commit isolé `chore: format`).
- [x] [W] Créer `scripts/verify.sh`, `check_file_size.sh`, `check_layers.sh`, `check_hardcoded_strings.sh`, `migrated_paths.txt` (vide) conformément à `06` §5 ; `chmod +x`.
- [x] [W] Créer `.github/workflows/verify.yml` (`08` §5) avec Flutter 3.50.1 épinglé.
- [x] [T] Créer `test/helpers/` (builders, fake_clock, hive_test_env, mocks, pump_app) et `test/fixtures/` (dont `diyanet_v1_9541_2026-12-11.json` capturé depuis le proxy) ; `arb_parity_test.dart`.
- [x] [T] Tests existants déplacés en miroir de `lib/` et toujours verts.
- [x] [W] Commandes de build documentées : `flutter run --dart-define-from-file=env/prod.json`, `flutter build apk --release --dart-define-from-file=env/prod.json`.
- [x] [✓] `verify` vert en local **et** en CI ; un clone neuf compile sans aucun fichier secret.
**Acceptation** : `git clone` → `flutter pub get` → `./scripts/verify.sh` vert ; app lancée sans clé ⇒ Coran en ligne affiche l'état `QURAN_KEY_MISSING`, le reste fonctionne.

## Slice 1 — Modèle d'erreurs, bootstrap & robustesse Hive
- [x] [V] `core/api/app_exception.dart` : `sealed AppException` + `ApiException`, `StorageException`, `DeviceException`, `DomainException`, enum `AppErrorCode` (tous les codes `ERROR_CATALOG`).
- [x] [S] `DioFactory` + fonction unique `mapDioError(DioException, {source})` : 400/429/503/504/401-403/autres, timeouts, connexion (DEF-09 : 504 ⇒ `NET_TIMEOUT`).
- [x] [S] Migrer `PrayerApiService`, `QuranApiService`, `HadithApiService` vers `AppException` ; supprimer l'ancienne hiérarchie et ses messages français.
- [x] [UI] `core/api/error_messages.dart` : `String errorMessage(AppLocalizations, AppException)` ; ajouter aux 3 ARB : `errorRateLimited`, `errorDiyanetStructure`, `errorQuranUnavailable`, `errorStorage`, `qiblaNoSensor`, `downloadAlreadyQueued` (réutiliser une clé existante si équivalente) ; `flutter gen-l10n`.
- [x] [S] `AppLog` (no-op release) ; remplacer `debugPrint`/`dev.log` épars.
- [x] [W] `app/bootstrap.dart` : `FlutterError.onError` + `PlatformDispatcher.instance.onError` en premier (DEF-18) ; `main.dart` ≤ 40 lignes.
- [x] [DB] `HiveService.init` : récupération des box de cache corrompues (`04` §5).
- [x] [T] `app_exception_mapping_test.dart` (chaque statut/type), `error_messages_test.dart` (chaque code → clé dans 3 langues), `hive_corruption_test.dart`, tests `hadith_api_service` adaptés.
- [x] [✓] `verify` vert ; erreur volontaire en debug ⇒ journalisée, pas d'écran rouge en release (build profile).

## Slice 2 — Design system, thème clair & composants partagés
- [x] [S] `core/theme/app_colors.dart`, `app_palette.dart` (`ThemeExtension`), `app_typography.dart`, `app_spacing.dart` (espaces + rayons) selon `05` §1.
- [x] [UI] `app_theme.dart` : `ThemeData` sombre et **clair** reconstruits sur les tokens (DEF-23) ; suppression de la palette « GitHub ».
- [x] [UI] `BlobBackground` paramétré par thème (§1.4) ; `AppScaffold` (écrans migrés) et `LegacyScaffold` + `LegacyDarkTheme` (écrans non migrés, rendus en sombre — ADR 0003) remplacent `GradientScaffold`.
- [x] [UI] `GlassCard` aux tokens ; nouveaux `PrimaryButton`, `SecondaryButton`, `SelectionSheet<T>`, `StatusBanner`, `EmptyState`, `ErrorState`, `LoadingSkeleton`, `OfflineBadge`, `FallbackBadge`, `SectionHeader`.
- [x] [UI] `app/app.dart`, `app/main_shell.dart`, `app/widgets/app_bottom_nav.dart` : `IndexedStack` **sans** `ValueKey` (transition par `AnimatedOpacity` des enfants ou suppression de l'animation) (DEF-10) ; Semantics + Tooltip localisés (`navHome`, `navQuran`, `navExplore`, `navSettings`) ; titre `MaterialApp` = « Muslim ».
- [x] [T] Tests : contraste des paires §1.2 (calcul WCAG dans un test pur), `AppBottomNav` (4 labels Semantics, sélection), `MainShell` conserve l'état d'un onglet (DEF-10 : position de scroll conservée après aller-retour).
- [x] [✓] `verify` vert ; recette visuelle clair/sombre du shell et des composants, 4 onglets sans régression dans les deux modes (ADR 0003) ; `app/` et `core/theme`, `core/widgets` ajoutés à `migrated_paths.txt`.

## Slice 3 — Horaires de prière (cœur)
- [x] [V] `features/prayer_times/domain/` : `PrayerKey` (enum), `DailyPrayerTimes`, `MonthlyPrayerSchedule`, `DataFreshness {fresh, aging, stale}` (DEF-13), `PrayerDataState` (sealed).
- [x] [S] Fonctions pures : `nextPrayer(schedule, now)`, `currentPrayer(...)`, `countdown(...)`, `freshness(cachedAt, now)`, `parseDiyanetDate`, `scheduleForMonth`, `completeSchedulesByMonth`, `isScheduleValidForMonth` (déplacées depuis `core/utils` + modèle).
- [x] [DB] `PrayerTimesRepository` (TX-01, `readCachedMonth`, `readCachedMonthsFrom`, `fetchAndCache`) au-dessus de `prayer_cache` et du proxy (`AppEnv.prayerApiBaseUrl`).
- [x] [W] `PrayerDataNotifier` (`Notifier.family` par district — l'état scellé `PrayerDataState` porte déjà le chargement, cf. 03 §2.1) : cache-first, single-flight (TX-02), retry 5 min, reconnexion, changement de mois via `clockProvider` ; `nextPrayerProvider`, `currentPrayerProvider`.
- [x] [UI] `PrayerHome` découpé (≤ 300 lignes/fichier) : `prayer_home_screen.dart`, `home_header.dart`, `next_prayer_card.dart`, `qibla_entry_button.dart`, `daily_verse_card.dart`, `prayer_list_panel.dart`, `exact_alarm_banner.dart` ; `OfflineBadge` branché sur `DataFreshness`.
- [x] [UI] Raffinement ADR 0004 : ordre prochaine prière → « Prières du jour » (`todayPrayers` ×3) → Qibla → verset du jour ; fondu sous l'en-tête fixe ; animations de l'Accueil sur `AppMotion` + `disableAnimations`.
- [x] [UI] Accueil compact ADR 0005 : ville alignée à droite ; liste des 6 prières repliée dans `NextPrayerCard` (carte entière tactile, `showAllPrayers`/`hideAllPrayers` ×3, `todayPrayers` retirée) ; tests repli/dépliage clair/sombre.
- [x] [UI] Révision ADR 0005 §5 : prochaine prière épinglée, cascade au dépliage, verre vert en thème clair, mouvement de l'Accueil (`PressableScale`, `RollingDigits`, entrées, changement de prière).
- [x] [UI] Révision ADR 0005 §6 : repliée, ligne de la prière qui suit la prochaine (`prayerTomorrow` ×3 si lendemain) ; carte des heures transparente (contour seul).
- [x] [T] Tous les exemples PRD §5.3, §5.4, §5.6 ; fixture réelle 403 lignes ⇒ mois persistés attendus ; transitions `03` §2.1 (dont interdites) ; repository avec Hive temporaire + `MockDio`.
- [x] [✓] `verify` vert ; recette : mode avion, pull-to-refresh (émulateur, clair/sombre) ; passage de minuit et de mois couverts par tests (`clockProvider`).

## Slice 4 — Notifications, notification persistante & widgets
- [x] [S] `core/notifications/notification_plan.dart` (pur) : `buildNotificationPlan(schedules, settings, now, l10n)` → liste d'entrées `(id, at, title, body, kind)` sur 30 jours, IDs §5.1 (DEF-02 via `readCachedMonthsFrom`).
- [x] [S] `NotificationScheduler` sérialisé + coalescent (TX-03, DEF-03) ; `NotificationService` réduit à l'exécution du plan.
- [x] [S] Nom du canal `prayer_channel` localisé (DEF-08) **sans changer son id**.
- [x] [W] `core/platform/` : `BatteryChannel`, `PersistentNotificationChannel` (`sync`/`clear` + repli), `HomeWidgetBridge` (clés TRD §4.2) ; tous les déclencheurs INV-07 passent par `NotificationScheduler.request`.
- [x] [T] `notification_plan_test.dart` (IDs 2 721 120/2 721 121, bascules, délais, passé ignoré, franchissement de mois, ≤ 360), `notification_scheduler_test.dart` (DEF-03), `fake_channels` pour `sync`/`clear`.
- [x] [✓] `verify` vert ; recette : notifications le 30 → 2 du mois suivant sans rouvrir l'app (DEF-02), persistante, widgets, redémarrage. *Recette émulateur 2026-12-12 : 208 alarmes exactes du 12/12 au 01/01 (limite du cache proxy), conservées après redémarrage ; persistante native affichée ; 17 clés widgets écrites. Non vérifié : déclenchement réel d'une alarme (horloge de l'image non modifiable).*

## Slice 5 — Onboarding & localisation
- [x] [V] `Province`, `District` (domain) ; `CityCatalogRepository` (asset, cache mémoire).
- [x] [S] `matchDistrict(placemark, provinces)` pur (PRD §5.8) + `turkish_text.dart` (`foldTurkish`, `normalizePlaceName`).
- [x] [DB] `LocationRepository` (geolocator/geocoding → `DeviceException`).
- [x] [W] `OnboardingNotifier` (`Notifier`) : `copyWith` à sentinelle, district remis à `null` au changement de province (DEF-01) ; `pendingOnboardingPermissions` traité par `MainShell` au premier affichage.
- [x] [UI] Découpage `onboarding_screen.dart` (splash, city_step, loading_step) avec `SelectionSheet`.
- [x] [UI] Raffinement ADR 0004 : logo du splash natif Android 12+ non rogné (asset centré dans la zone sûre de l'icône, sans traits de construction).
- [x] [T] `DEF-01: changing province clears district`, normalisation (İstanbul, Üsküdar, « (Merkez) »), matching exact/containment/merkez, widget test : « Continuer » désactivé après changement de province.
- [x] [✓] `verify` vert ; recette : GPS accordé/refusé/définitivement refusé. *Recette Pixel 10 Pro 2026-12-12 : détection réelle MUŞ (Merkez) ; refus ⇒ snackbar ; 2ᵉ refus ⇒ réglages de l'app ; DEF-01 (İZMİR ⇒ district vidé, « Devam » désactivé) ; permissions demandées après l'affichage de l'accueil ; splash Android 12+ vérifié sur émulateur.*

## Slice 6 — Réglages, À propos & mise à jour
- [x] [DB] `SettingsRepository` (`read`, `update`) ; `hadithLangue` toujours réécrit = `langue`, jamais lu.
- [x] [W] `SettingsNotifier` + TX-05 (district) et TX-06 (langue) ; délai et bascules ⇒ `NotificationScheduler.request`.
- [x] [UI] Découpage `settings_screen.dart` : une section par fichier (`appearance_section`, `language_section`, `location_section`, `reminder_section`, `notifications_section`, `about_section`) ; `ToggleTile` avec noms localisés et heure **réactive** (DEF-08).
- [x] [UI] `About` : pied de page localisé (DEF-08).
- [x] [UI] Raffinement ADR 0004 : `core/widgets/app_top_bar.dart` (`tab`/`page`, retour avec `tooltip` localisé, tests clair/sombre) adopté par Réglages et À propos ; `SectionHeader` et interrupteurs à couleur unique ; valeurs d'À propos alignées à droite.
- [x] [S] `features/app_update/` : `AppRelease`, `isNewerVersion` pur (PRD §5.7), `AppUpdateRepository`, dialogue localisé (DEF-08), une vérification par process.
- [x] [T] `isNewerVersion` (exemples §5.7), TX-05/TX-06 (scheduler appelé, providers invalidés), widget test bascule ⇒ `request`.
- [x] [✓] `verify` vert ; recette : changer langue ⇒ notifications et widgets dans la nouvelle langue.

## Slice 7 — Coran : lecture
- [x] [V] Domain : `Surah`, `Verse`, `QuranFavorite` (+ `lang`), `LastRead`, `juzStartSurah` ; décodeurs `quran_cache_utils` déplacés en `data/`.
- [x] [DB] `QuranRepository` (chapitres, sourate LRU TX-09, verset du jour, recherche + repli hors ligne) ; `QuranUserDataRepository` (TX-07, compat favoris sans `lang`).
- [x] [S] URL audio verset durcie (absolue / `//` / relative) ; `translationFontSize` pur (§5.14) ; `translationText` pur.
- [x] [W] Éclatement de `quran_provider.dart` (723 l.) : `quran_providers.dart` (chapitres, sourate), `daily_verse_provider.dart`, `quran_search_notifier.dart`, `quran_reading_prefs_notifier.dart` ; `activeTabProvider` déplacé dans `app/`.
- [x] [UI] Découpage `quran_screen.dart` (928 l.) et `surah_screen.dart` (1326 l.) : `surah_list`, `juz_grid`, `quran_search_results`, `resume_reading_card` (libellé verset localisé — DEF-08), `verse_tile`, `verse_actions_sheet`, `surah_header`, `reading_position_tracker` ; `favorites_screen.dart` (traduction de la langue du favori — DEF-06).
- [x] [UI] Raffinement ADR 0004 : A− / A+ retirés de dessus les versets → action « Aa » (`textSize`) dans `AppTopBar` ouvrant un sheet ; bouton récitateur à icône de voix (`reciter`) ; notes `<sup>` retirées avec leur contenu dans `translationText` (verset du jour compris) ; « ayet » remplacé par `versesCount` ×3 ; `AppTopBar` sur Coran, sourate et Favoris.
- [x] [T] `DEF-06: favorite stores current-language translation`, validations §5.10, LRU §5.12, recherche hors ligne, URL audio (3 formes), `translationFontSize` (24→15, 16→10, 40→22).
- [x] [✓] `verify` vert ; recette : reprise de lecture, favoris en fr/en/tr, recherche hors ligne.

## Slice 8 — Coran : audio
- [x] [S] `QuranAudioHandler.claimControls(owner, callbacks)` / `releaseControls(owner)` (TX-10, DEF-04).
- [x] [DB] `QuranAudioCatalogRepository` (récitateurs, fichiers, URLs versets, caches de repli).
- [x] [W] `VerseAudioNotifier` et `FullSurahAudioNotifier` (éclatement de `full_surah_audio_provider.dart`, 1128 l.) ; exclusion mutuelle ; contrôles réclamés **uniquement au démarrage de la lecture** ; marque-page 3 s.
- [x] [UI] Découpage `quran_audio_screen.dart` (1165 l.) : `reciter_selector`, `resume_listening_card`, `surah_audio_list`, `full_surah_player_bar`.
- [x] [UI] Raffinement ADR 0004 : une action principale par ligne (lecture), statut de téléchargement en icône secondaire ; placeholder de recherche adapté aux sourates ; `AppTopBar.page`.
- [x] [T] `DEF-04: opening a surah does not steal media controls from full-surah playback`, marque-page (round-trip, bornes), auto-avance sautant les pistes indisponibles, exclusion mutuelle.
- [ ] [✓] `verify` vert ✅ ; recette Pixel 10 Pro ✅ contrôles notification dans les deux modes, bascule de mode, DEF-04, stop système + reprise du marque-page — ⏳ **écran verrouillé restant à vérifier**.

## Slice 9 — Coran : téléchargements
- [x] [S] `requiredStorage` pur (§5.13), validation MP3 (INV-11) en `domain/`, mapping `start` → `DownloadStartOutcome`.
- [x] [DB] `QuranDownloadRepository` (fichiers locaux, suppression, espace utilisé, canal natif) ; définition Wi-Fi unifiée = réseau non facturé (DEF-14).
- [x] [W] `DownloadQueueNotifier` : polling 700 ms **uniquement** si écran monté ou statut actif (DEF-15 inclus) ; téléchargement unitaire refusé si la file native traite la même sourate (`DOWNLOAD_CONFLICT`, DEF-14) et soumis à « Wi-Fi uniquement ».
- [x] [UI] Découpage `quran_downloads_screen.dart` (886 l.) : `downloads_header`, `queue_status_card`, `download_filters`, `downloadable_surah_tile`, `download_confirm_dialog`, `delete_all_dialog`.
- [x] [UI] Raffinement ADR 0004 : barre d'action toujours visible (télécharger désactivé sans sélection) ; `AppTopBar.page`.
- [x] [T] `DEF-14` (conflit + Wi-Fi unitaire), mapping des statuts natifs, `requiredStorage` (170 MiB), signature MP3, arrêt du polling à l'inactivité.
- [ ] [✓] `verify` vert ✅ ; recette Pixel 10 Pro ✅ lot en Wi-Fi (liste et espace rafraîchis), perte de Wi-Fi (`waiting_wifi` puis reprise `Range` au retour), redémarrage pendant un lot (processus tué, réinstallation : le worker reprend), pause/reprise/annulation depuis l'écran — ⏳ **pause/reprise depuis la notification à revérifier** (échouait avant le correctif de course natif ci-dessous).
  - Correctifs natifs trouvés en recette : (1) une écriture de progression en vol du worker écrasait `paused`/`idle` par `running` (pause sans effet, statut `running` avec file vide) ⇒ verrou + garde dans `updateRunningState`, et côté Dart une file vide hors `complete` se lit `idle` (DEF-15) ; (2) la perte du Wi-Fi donnait `error` (IOException avant l'arrêt par contrainte) ⇒ `waiting_wifi` + `Result.retry()` si « Wi-Fi uniquement » et plus de réseau non facturé (docs/03 §2.6).

## Slice 10 — Hadiths
- [x] [V] Domain : `HadithEdition`, `Hadith`, `HadithSection`, `HadithFavorite` ; rejet des `hadithnumber` non entiers (`HADITH_PARSE_ERROR` partiel : entrée ignorée et journalisée).
- [x] [DB] `hadith_cache` ouvert en `LazyBox<String>` (DEF-16) ; `HadithRepository` (édition + repli anglais), `HadithUserDataRepository`.
- [x] [S] `dailyHadith(items, date)` pur (§5.9) ; recherche pure (texte / numéro).
- [x] [W] `HadithEditionNotifier` (`AsyncNotifier.family(lang, collection)`), sélection/recherche/police en `Notifier`.
- [x] [UI] Découpage `hadith_screen.dart` (1182 l.) et `hadith_detail_screen.dart` (565 l.) : `collection_chips`, `hadith_search_bar`, `resume_hadith_banner`, `hadith_list`, `hadith_card`, `hadith_actions_sheet`, `hadith_page`, `hadith_detail_actions` ; chaque page de `PageView` porte sa propre édition (DEF-05).
- [x] [UI] Raffinement ADR 0004 : textes de hadith alignés à gauche (liste, détail, Hub) ; `AppTopBar.page` sur la liste et le détail.
- [x] [T] `DEF-05: favorite toggle uses the page's own edition`, `DEF-16` (box lazy : aucune édition chargée au démarrage), `dailyHadith` (dayOfYear 344 au 2026-12-11), repli anglais (tr/qudsi), recherche.
- [x] [✓] `verify` vert ; recette : mémoire au démarrage avec 3 éditions en cache, favoris mixtes. _Fait sur Pixel 10 Pro (build debug, cache hadith 22 Mo, 5 éditions) : PSS au démarrage à froid ≈ 579 Mo contre ≈ 612 Mo avant (moyenne de 3 mesures, −33 Mo) ; favoris `eng-qudsi#1` + `fra-bukhari#1` : retirer la page 2 du lecteur n'a retiré que l'entrée française (DEF-05)._

## Slice 11 — Qibla, Hub & Calendrier
- [x] [S] `features/qibla/domain` : `qiblaBearing`, `qiblaRelativeAngle`, `isAligned` (§5.2), `QiblaStatus` sealed (+ `QiblaPermissionRationale`, ADR 0004 §7) ; `core/utils/qibla_calculator.dart` supprimé.
- [x] [W] `QiblaNotifier` (machine `03` §2.4, réinit au resume) ; `LocationRepository` réutilisé (+ `isServiceEnabled`, `access`/`requestAccess`, `openLocationSettings`) ; `CompassRepository` ; cap, alignement et bascule d'alignement en providers dérivés (seul le pivotement suit le capteur).
- [x] [UI] Découpage `qibla_screen.dart` (902 l.) : `qibla_compass` + `qibla_dial_painter` (CustomPainter), `qibla_halo`, `qibla_status_badge`, `qibla_error_view`, `qibla_rationale_view`, `qibla_ready_view`, `qibla_info_footer` ; taille du cadran `min(45 % de la hauteur, largeur − marges)` bornée [180, 320] (la formule littérale `min(w, h) × 0,45` donnait 185 px en portrait, corrigée dans PRD M6.4 et `05` PLAT-02).
- [x] [UI] `hub_screen.dart` (376 l.) découpé (`hub_tile`, `daily_hadith_card`) ; `calendar_screen.dart` (413 l.) découpé (`month_grid`, `day_cell`, `day_detail_sheet`, `weekday_header`, `calendar_month_header`) avec `calendarDataProvider` en `Provider` (jours du domaine `DailyPrayerTimes`) et `calendarMonthDaysProvider` ; règles de grille pures dans `calendar/domain`.
- [x] [UI] Raffinement ADR 0004 : écran d'explication avant la permission Qibla (`qiblaPermissionRationale`, `qiblaPermissionContinue` ×3) et badge d'état non interactif ; calendrier : aujourd'hui en cercle `accentNext`, vendredi en `accentPositive` gras, icônes Material dans `DayDetail` ; Hub en grille 2 colonnes ; `AppTopBar` sur les trois écrans.
- [x] [T] Qibla (İstanbul 151,6°, New York 58,5°, alignement 2,6° vs 11,6°), transitions Qibla (dont `NoSensor` terminal), grille calendrier (lundi en premier, jours sans données non cliquables).
- [x] [✓] `verify` vert ; recette boussole sur appareil réel. _Fait sur Pixel 10 Pro (sombre et clair) : boussole réelle, alignement (badge, halo, vibration), cap localisé ; Hub (2 tuiles, hadith du jour ⇒ Bukhari filtré) ; Calendrier (aujourd'hui cerclé, fiche du jour avec icônes, janvier sans données inerte sauf le 1ᵉʳ). L'écran d'explication n'a pas été vu sur l'appareil (permission déjà accordée, non révoquée) : couvert par les tests de widget._

## Slice 11.1 — Calendrier hégirien (ADR 0006)
- [x] [S] `tabularHijri` structuré (`HijriDate`) ; `parseDiyanetHijri` (lettres turques et casse ignorées) ; `calendarHijriDays` (Diyanet, sinon calcul recalé sur le jour chargé le plus proche à ≤ 45 jours, PRD §5.15) ; `hijriSpan`.
- [x] [W] `calendarMonthHijriProvider` (par mois, hors `build`).
- [x] [UI] Jour hégirien sous chaque jour (mois abrégé le 1ᵉʳ), mois hégiriens couverts sous le titre, libellé lecteur d'écran ; clés ARB ×3 `hijriMonth`, `hijriMonthShort`, `calendarDaySemantics`.
- [x] [T] Lecture Diyanet (« Rebiulevvel » = « Rebiülevvel »), vecteurs §5.5, alignement sans doublon ni saut, repli au-delà de 45 jours, grille (« 1 Raj » le 10 décembre 2026).
- [x] [✓] `verify` vert ; recette Pixel en clair et en sombre.

## Slice 11.2 — Widgets et notification persistante redessinés (ADR 0007)
- [x] [S] `WidgetPrayers` : état de chaque prière du jour de la prochaine (passée / prochaine / à venir) ; tests JVM.
- [x] [UI] Widget 2×2 : compte à rebours `Chronometer`, « prière · heure », frise de 6 points, ville ; `next_label` en description d'accessibilité ; variante large ≥ 250 dp avec frise nommée. *Recette Pixel 2026-12-13 en sombre et en clair.*
- [x] [UI] Widget 3×3 : lignes avec point de frise, passées atténuées, prochaine sur pastille orange avec compte à rebours.
- [x] [UI] Couleurs `values/` + `values-night/` (clair menthe, jamais blanc) ; coins système Android 12+. *Validé sur le Pixel 2026-12-13.*
- [x] [W] Notification : titre sans emoji (ARB ×3), prières passées du jour dans `entries`, repli Flutter sur la première entrée future ; `ProgressStyle` Android 16+.
- [x] [T] `buildPersistentEntries` (passées du jour incluses), repli Flutter.
- [x] [✓] `verify` vert ; recette Pixel widgets en clair et en sombre, notification. *Widgets validés en clair et en sombre ; notification vérifiée le 2026-12-13 (titre, ville, compte à rebours, frise de 5 segments).*

## Slice 11.3 — Progression des hadiths (ADR 0008) et rafraîchissement des widgets (DEF-24)
- [x] [S] `downloadFraction(received, total)` (domain) : `null` si total inconnu, bornée [0, 1], arrondie au pour cent inférieur.
- [x] [D] `HadithApi` : client sans décompression automatique, octets + `onProgress`, gzip/UTF-8/JSON décodés par `compute` ; `HadithRepository.edition(…, onProgress:)`.
- [x] [W] `hadithDownloadProgressProvider` (autoDispose, par clé d'édition), alimenté par `HadithEditionNotifier`.
- [x] [UI] `HadithHome` : bloc de progression au-dessus des cartes de chargement ; ARB ×3 `hadithDownloading`, `hadithDownloadingPercent`, `hadithDownloadOnce`.
- [x] [W] `HomeWidgetBridge` : `qualifiedAndroidName` (DEF-24).
- [x] [T] `downloadFraction` ; API (gzip, identité, progression, repli `.json`) ; bloc de progression ; `DEF-24: …`.
- [x] [✓] `verify` vert ; recette Pixel sur Wi-Fi lent (progression visible) et widgets rafraîchis après changement de langue. *Validé par l'utilisateur le 2026-12-13.*

## Slice finale — Durcissement production & audit `PROD_CONFIG`
- [x] [W] Activer `strict-casts: true` ; corriger toutes les violations.
- [x] [W] Étendre `check_file_size.sh`, `check_layers.sh`, `check_hardcoded_strings.sh` à **tout** `lib/` (suppression de `migrated_paths.txt`).
- [x] [W] Vérifier qu'aucun `StateNotifier`/`StateProvider` ne subsiste.
- [x] [T] Couverture : rapport ≥ 90 % `domain/`, ≥ 80 % `data/` + `application/` ; `hive_compat_test.dart` (données v2.7.2). *Mesure 2026-12-12 : domain 100 %, application 81,8 %, data 84,9 %.*
- [x] [W] Passer chaque ligne de `PROD_CONFIG.md` à ✅ (ou justification) ; mettre à jour `CLAUDE.md`, `AGENTS.md`, `README.md` (build avec `--dart-define-from-file`). *Audit 2026-12-12 : correctifs STO-04 (`.part` orphelins), SEC-11 (URL audio en https), PERF-04 (compte à rebours suspendu hors écran) ; lignes ⏳ = étapes release (APK signé, recette, publication).*
- [x] [UI] Retrait de `LegacyScaffold`/`LegacyDarkTheme`/`UserThemeScope` (ADR 0003 §5) : onboarding et dialogues au thème de l'utilisateur, après aperçu validé. *Aperçu validé le 2026-12-13 ; correctif : étape de chargement centrée.*
- [x] [UI] Recette complète `08` §6 sur appareil physique (mise à jour par-dessus 2.7.2). *Pixel 2026-12-13 ; correctifs ADR 0008 et DEF-24.*
- [x] [W] Bump de version (`2.8.0+2`) *(fait)*, APK release signé, publication GitHub Release (asset `.apk` pour `AppUpdateRepository`). *v2.8.0 publiée le 2026-12-13.*
- [x] [✓] `verify` vert ; 0 fichier > 300 lignes ; 0 issue d'analyse ; release publiée.

---

## Backlog (hors roadmap — via `spec-evolve`)
| Défaut | Résumé |
| :--- | :--- |
| DEF-07 | Ouvrir un cüz au verset de début exact (table `juz → verseKey`). |
| DEF-11 | Calendrier alimenté par tous les mois en cache. |
| DEF-12 | Déclinaison magnétique, invite de calibration, lissage du cap. |
| DEF-17 | Tolérer une traduction manquante sur un verset. |
| DEF-21 | Aligner le namespace Gradle sur `com.ismaeldev.muslim`. |
| — | Réglage on/off de la notification persistante. |
| — | Migration Riverpod 3 / Drift (ADR dédié). |
| — | Migration `package:material_ui` / `cupertino_ui` et retrait de l'`ignore` `deprecated_member_use` (ADR 0002). |
