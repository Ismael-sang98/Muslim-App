# 02 — TRD : Spécification technique

> Références : [01_PRD.md](./01_PRD.md) · [GLOSSARY.md](./GLOSSARY.md) · [ADR 0001](./adr/0001-stack-and-architecture.md) · [04_DATABASE_SCHEMA.md](./04_DATABASE_SCHEMA.md) · [ERROR_CATALOG.md](./ERROR_CATALOG.md) · [09_RBAC_PERMISSIONS.md](./09_RBAC_PERMISSIONS.md)

---

## 1. Architecture système & matrice de stack

```mermaid
flowchart LR
  subgraph Device["Appareil Android"]
    subgraph Flutter["Process Flutter (Dart)"]
      UI["presentation/ (écrans, widgets)"] --> APP["application/ (Riverpod Notifiers)"]
      APP --> DOM["domain/ (fonctions pures)"]
      APP --> DATA["data/ (repositories)"]
      DATA --> HIVE[("Hive: 7 box")]
      DATA --> DIO["Dio clients"]
      APP --> NS["NotificationService"]
      APP --> PLAT["core/platform (MethodChannels)"]
    end
    subgraph Native["Code natif Kotlin"]
      PN["PersistentPrayerNotificationManager"]
      WG["NextPrayer / PrayerTimes WidgetProviders + WidgetPrayers"]
      WS["PrayerWidgetUpdateScheduler (AlarmManager)"]
      QD["QuranDownloadManager + Worker (WorkManager)"]
      BAT["Battery optimization channel"]
    end
    PLAT <--> PN & QD & BAT
    PLAT -->|home_widget SharedPrefs| WG
    WS --> WG
    NS -->|flutter_local_notifications| OS["AlarmManager / NotificationManager"]
  end
  DIO -->|HTTPS| PROXY["Proxy Diyanet (Vercel)"] -->|scrape| DIY["namazvakitleri.diyanet.gov.tr"]
  DIO -->|HTTPS + X-Auth-Token| QC["api.quran.com v4"]
  DIO -->|HTTPS| JSD["cdn.jsdelivr.net hadith-api@1"]
  DIO -->|HTTPS| GH["api.github.com releases"]
  QD -->|HTTPS Range| AUD["CDN audio quran.com"]
  Flutter -->|just_audio streaming| AUD2["verses.quran.com / CDN audio"]
```

| Dimension | Choix |
| :--- | :--- |
| Client | Flutter (Dart ^3.12.2), Android uniquement |
| État | flutter_riverpod 2.x — `Notifier`/`AsyncNotifier` pour le code touché |
| Persistance locale | Hive 2 (3 adapters + 4 box JSON) — détails `04_DATABASE_SCHEMA.md` |
| Backend | Aucun backend propriétaire hormis le proxy Diyanet (Node ≥ 20, Express 5, Vercel serverless) |
| Auth | Aucune authentification utilisateur ; clé `X-Auth-Token` applicative pour quran.com |
| Services tiers | Proxy Diyanet, api.quran.com v4, jsDelivr (fawazahmed0/hadith-api@1), GitHub Releases API, géocodeur plateforme Android (`geocoding`) |
| Tâches de fond | AlarmManager (flutter_local_notifications, scheduler widgets, notification persistante), WorkManager (téléchargements Coran), `audio_service` (foreground service media) |
| Distribution | APK release signé (R8 minify + shrinkResources) publié sur GitHub Releases |

---

## 2. Authentification, sécurité & confidentialité

| Sujet | Règle |
| :--- | :--- |
| Identité utilisateur | Inexistante. Rôle unique `device_user` (cf. RBAC). |
| Clé quran.com | Injectée au build : `flutter build apk --release --dart-define-from-file=env/prod.json`. Lue par `AppEnv.quranApiKey = String.fromEnvironment('QURAN_API_KEY')`. Si vide ⇒ `AppEnv.hasQuranApiKey == false` ⇒ tout appel quran.com lève `QuranKeyMissingException` (`QURAN_KEY_MISSING`) **sans requête réseau**. |
| En-têtes | quran.com : `X-Auth-Token: <clé>` ; GitHub : `Accept: application/vnd.github+json` ; aucun autre en-tête d'identification. |
| Transport | HTTPS exclusivement ; `usesCleartextTraffic` non activé. |
| Données envoyées | Proxy : `ville={districtId}` uniquement. quran.com : ids de sourate/récitateur, requête de recherche saisie. GitHub : aucune donnée. Jamais de coordonnées GPS hors de l'appareil (le géocodage inverse passe par le service système Android). |
| Journalisation | `dart:developer log` / `debugPrint` uniquement en debug (`kDebugMode`). Interdits dans les logs : clé API, coordonnées GPS, contenu des favoris. |
| Sauvegarde Android | `android:allowBackup="false"` (aucune donnée exportée via Auto Backup). |
| Rate limiting | Côté proxy : 30 req/min/IP. Côté app : au plus **1 requête prières en vol** par district (single-flight) + retry auto **≥ 5 min**. |
| Proxy | Helmet, CORS `*`, validation `^\d{1,10}$`, aucun secret requis côté serveur pour la v1. |

---

## 3. Contrats d'API externes (consommés)

### 3.1 Proxy Diyanet — `PrayerApiService`
| Élément | Valeur |
| :--- | :--- |
| Méthode + URL | `GET https://api-diyanet-horaires.vercel.app/api/horaires/mensuel?ville={districtId}` |
| Validation entrée | `districtId` ~ `^\d{1,10}$`, issu exclusivement de `villes_turquie.json` |
| Timeouts | connect 10 s, receive 15 s |
| Succès (200) | `{ success: true, ville_id: string, source: "diyanet_officiel", derniere_mise_a_jour: ISO-8601, total_jours: int, horaires: DiyanetDayDto[] }` |
| `DiyanetDayDto` | `{ date: "13 Haziran 2026 Cumartesi", date_hijri: string, imsak, gunes, ogle, ikindi, aksam, yatsi: "HH:MM" }` |
| Contenu | Concaténation : tableau hebdomadaire (7) + fenêtre glissante (30 jours dès aujourd'hui) + année civile (365/366). Doublons attendus ⇒ dédupliqués côté app. |
| Mapping erreurs | `success != true` ou `horaires == null` ⇒ `PRAYER_INVALID_PAYLOAD` ; 400 ⇒ `NET_BAD_REQUEST` ; 503 ⇒ `DIYANET_STRUCTURE_CHANGED` ; 504 ⇒ `NET_TIMEOUT` (**correction DEF-09**, aujourd'hui `NET_SERVER`) ; 429 ⇒ `NET_RATE_LIMITED` ; autre ≥ 400 ⇒ `NET_SERVER` ; timeout Dio ⇒ `NET_TIMEOUT` ; erreur de connexion ⇒ `NET_OFFLINE` |
| Post-traitement | `completePrayerSchedulesByMonth` (PRD §5.3) puis persistance de chaque mois complet |

### 3.2 api.quran.com v4 — `QuranApiService`
Base `https://api.quran.com/api/v4`, en-tête `X-Auth-Token`, timeouts 10 s / 15 s. Traductions `77,31,20`.

| # | Méthode + chemin | Paramètres | Usage | Réponse exploitée |
| :--- | :--- | :--- | :--- | :--- |
| Q1 | `GET /chapters` | — | Liste des 114 sourates | `chapters[{id, name_simple, name_arabic, verses_count, translated_name{name}, revelation_place}]` |
| Q2 | `GET /verses/by_chapter/{id}` | `translations=77,31,20&fields=text_uthmani,verse_key&per_page=300` | Texte d'une sourate | `verses[{verse_key, verse_number, text_uthmani, translations[{resource_id, text}]}]` |
| Q3 | `GET /verses/random` | idem Q2 sans `per_page` | Verset du jour | `verse{…}` |
| Q4 | `GET /resources/chapter_reciters` | `language={tr\|en\|fr}` ; repli `GET /audio/qaris` sur toute `DioException` | Récitateurs sourate | `reciters[{id, name, translated_name}]` |
| Q5 | `GET /chapter_recitations/{reciterId}` | — | Fichiers MP3 par sourate | `audio_files[{chapter_id, audio_url, file_size, format}]` |
| Q6 | `GET /resources/recitations` | — | Récitateurs verset | `recitations[{id, reciter_name, style}]` |
| Q7 | `GET /recitations/{id}/by_chapter/{chapterId}` | `per_page=300` | URL audio par verset | `audio_files[{verse_key, url}]` ; URL finale = `url` si absolue (`http…` ou `//…` ⇒ préfixée `https:`), sinon `https://verses.quran.com/` + `url` (**durcissement**) |
| Q8 | `GET /search` | `q`, `size=20`, `translations={id langue}` | Recherche | `search.results[{verse_key, text, translations}]` |

`GET /chapter_recitations/{reciterId}/{chapterId}` (`fetchSurahAudioUrl`) est **supprimé** (code mort DEF-20).
Mapping erreurs : timeout ⇒ `NET_TIMEOUT` ; connexion ⇒ `NET_OFFLINE` ; 401/403 ⇒ `QURAN_KEY_REJECTED` ; autre ⇒ `NET_SERVER` ; JSON invalide ⇒ `CACHE_CORRUPT`/`QURAN_PAYLOAD_INVALID`.

### 3.3 Hadith CDN — `HadithApi` (`features/hadith/data/`, slice 10)
| Élément | Valeur |
| :--- | :--- |
| URL primaire | `GET https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/{edition}.min.json` |
| Repli | Sur 404 ou ≥ 500 : `GET …/{edition}.json` |
| Timeouts | 10 s / 15 s |
| Réponse | `{ metadata{ name, sections{ "n": name }, section_details{ "n": { hadithnumber_first, hadithnumber_last } } }, hadiths[{ hadithnumber: num, text, grades[{ name, grade }] }] }` |
| Transfert | Client HTTP dédié sans décompression automatique (`autoUncompress = false`), `Accept-Encoding: gzip`, réponse en octets : le `Content-Length` compressé donne le total de `onProgress(received, total)` (ADR 0008). |
| Décodage | `HadithApi.fetchEdition` décompresse (gzip si `Content-Encoding` l'indique), décode UTF-8 puis JSON **hors du thread UI** (`compute`) et renvoie le JSON brut ; `HadithCodec` (data) le normalise dans `HadithRepository`. Le JSON du cache est décodé hors du thread UI (`compute`). |
| Normalisation | `hadithnumber` : **rejet** des numéros non entiers (`7.5`, `"7"`, absent ; `7.0` accepté) — entrée ignorée et journalisée `HADITH_PARSE_ERROR`, le reste de l'édition est servi ; HTML retiré, espaces fusionnés ; `grade` = premier grade non vide ; sections triées par `first` |
| Erreurs | `FormatException` ⇒ `HADITH_PARSE_ERROR` ; Dio ⇒ mapping §3.1 ; édition `null` pour la langue ⇒ **pas une erreur** : repli `eng-*` + `usedFallback = true` |

### 3.4 GitHub Releases — `AppUpdateRepository` (`features/app_update/`)
`GET https://api.github.com/repos/Ismael-sang98/Muslim-App/releases/latest`, timeouts 8 s. Exploite `tag_name`, `html_url`, `assets[{name, browser_download_url}]`. Toute erreur ⇒ `UPDATE_CHECK_FAILED` **silencieuse**. Textes du dialogue localisés (**correction DEF-08**).

---

## 4. Contrats internes (IPC & services)

### 4.1 MethodChannels (immuables — INV-08)
| Canal | Méthode | Arguments (Dart → Kotlin) | Retour | Erreur |
| :--- | :--- | :--- | :--- | :--- |
| `namaz_vakti/battery` | `isIgnoringBatteryOptimizations` | — | `bool` | `PLATFORM_CHANNEL_FAILED` ⇒ supposé `true` |
| | `requestIgnoreBatteryOptimizations` | — | `void` | silencieuse |
| `namaz_vakti/persistent_notification` | `sync` | `{ entries: [{ title: String, scheduledAtMillis: int }], city: String, channelName: String, channelDescription: String }` | `void` | repli Flutter `show(999999)` |
| | `clear` | — | `void` | silencieuse |
| `namaz_vakti/quran_downloads` | `start` | `{ entries: [{ reciter_id: int, chapter_id: int, name: String, arabic_name: String, url: String, file_size: int, format: "mp3" }], wifi_only: bool, labels: { channel, channel_description, title, pause, resume, cancel, waiting, paused, error, complete } }` (entrées sans `url`/`chapter_id`/`reciter_id` ignorées) | `{ status: "empty" }` ou `{ status: "insufficient_storage" \| "queued" \| "waiting_wifi", required_bytes: int, available_bytes: int }` ; Dart mappe vers `DownloadStartOutcome` (`queued`/`waiting_wifi` ⇒ `started`) | `DOWNLOAD_FAILED` |
| | `pause` / `resume` / `cancel` | — | `void` | silencieuse |
| | `getState` | — | `{ status: DownloadStatus, queue: [entry…], total: int, completed: int, progress: double 0..1, current_chapter: int, current_name: String, wifi_only: bool }` | `PlatformException` ⇒ `{status: "idle"}` |

### 4.2 Clés `home_widget` (immuables)
Le rafraîchissement passe `qualifiedAndroidName: 'com.example.namaz_vakti.<Provider>'` : les classes vivent dans le namespace Gradle, pas sous l'`applicationId` (DEF-24).

`next_label`, `city`, `date`, `language_code`, `prayer_schedule_json` (`[{date:"YYYY-MM-DD", imsak…yatsi:"HH:MM"}]`), `p_{imsak|gunes|ogle|ikindi|aksam|yatsi}_name`, `p_{…}_time`. Providers mis à jour : `NextPrayerWidgetProvider`, `PrayerTimesWidgetProvider`.

### 4.3 Actions Android (immuables)
`com.ismaeldev.muslim.REFRESH_PERSISTENT_PRAYER` (request code 99117, content intent 99118), `com.ismaeldev.muslim.UPDATE_PRAYER_WIDGETS` (99119), canal audio `com.ismaeldev.muslim.quran_audio`, WorkManager `quran_complete_surah_downloads`, notifications de téléchargement 880021/880022 sur canal `quran_downloads`.

### 4.4 Repositories cibles (couche `data/`)
Toutes les méthodes renvoient des types du `domain/` et lèvent uniquement des sous-types de `AppException` (cf. ERROR_CATALOG).

| Repository | Méthodes | Source |
| :--- | :--- | :--- |
| `PrayerTimesRepository` | `MonthlyPrayerSchedule? readCachedMonth(districtId, monthKey)` · `List<MonthlyPrayerSchedule> readCachedMonthsFrom(districtId, monthKey)` · `Future<Map<String, MonthlyPrayerSchedule>> fetchAndCache(districtId)` · `DateTime? cachedAt(districtId, monthKey)` | Hive `prayer_cache` + proxy |
| `SettingsRepository` | `AppSettings read()` · `Future<void> update(AppSettings Function(AppSettings))` | Hive `settings` key 0 |
| `CityCatalogRepository` | `Future<List<Province>> loadProvinces()` (cache mémoire après 1ᵉʳ chargement) | asset `villes_turquie.json` |
| `LocationRepository` | `Future<GeoPosition> currentPosition({Duration timeLimit})` · `Future<GeoPosition?> lastKnown()` · `Future<PlaceNames?> reverseGeocode(GeoPosition)` (noms du domaine, pas le type `Placemark`) · `isServiceEnabled()` · `access()` / `requestAccess()` → `LocationAccess` (`granted`/`denied`/`deniedForever`, sans type du plugin) · `openAppSettings()` · `openLocationSettings()` — `lib/core/location/` (réutilisé par la Qibla) | geolocator + geocoding |
| `CompassRepository` | `hasSensor` · `Stream<double>? headings()` (`null` sans boussole, lectures sans cap ignorées) — `features/qibla/data/` | flutter_compass |
| `QuranRepository` | `chapters()` · `surahVerses(id)` · `dailyVerse(today)` · `search(query, lang)` · `offlineSearch(query, lang)` | quran.com + `quran_cache` + `quran_content_cache` |
| `QuranUserDataRepository` | `lastRead` get/set · `favorites` get/toggle · `arabicFontSize` get/set · `wifiOnly` get/set | `quran_cache` |
| `QuranAudioPrefsRepository` | `verseReciterId` get/set (défaut 7) · `chapterReciterId` get/set · `bookmark` get/set (`FullSurahResumeBookmark`, entrée illisible supprimée) | `quran_cache` |
| `QuranAudioCatalogRepository` | `chapterReciters(lang)` · `chapterAudioFiles(reciterId)` · `verseReciters()` · `verseAudioUrls(recitationId, chapterId)` | quran.com + cache (`chapter_reciters_{lang}`, `chapter_audio_files_{id}` : réponse non vide ⇒ remplace ; échec ⇒ cache non vide) |
| `QuranAudioPlayer` (`core/audio`, implémenté par `QuranAudioHandler`, injecté par `quranAudioPlayerProvider`) | `statusStream` · `errorStream` · `position`/`duration` · `playVerse` · `playSurah` · `play/pause/seek/stop` · `claimControls(owner, callbacks)` · `releaseControls(owner)` · `controlsOwner` | `audio_service` + `just_audio` |
| `QuranDownloadRepository` | `wifiOnly` get/set · `downloadedFiles(reciterId)` (`{chapterId: taille}`, espace utilisé = somme) · `deleteLocal(reciterId, chapterId)` · `deleteAll(reciterId)` · `startBatch(...)` → `(DownloadStartOutcome, requiredBytes, availableBytes)` · `pause/resume/cancel` · `readState()` (une lecture ; le **polling 700 ms appartient à `DownloadQueueNotifier`**, DEF-15). Fichier local jouable : `LocalSurahAudio.pathOf` (INV-11 vérifié à la lecture) | FS (`SurahAudioFiles`) + `core/platform/quran_download_channel.dart` |
| `HadithRepository` | `edition(lang, collection)` → `(HadithEdition, usedFallback)` · `refresh(...)` : le cache n'est remplacé qu'après décodage réussi (un refresh en échec garde l'édition en cache et à l'écran) | jsDelivr + `hadith_cache` |
| `HadithUserDataRepository` | favoris (list/toggle/isFavorite) · progression (get/set par recueil) | `hadith_favorites`, `hadith_progress` |
| `AppUpdateRepository` | `Future<AppRelease?> latestRelease()` | GitHub |

---

## 5. Algorithmes transactionnels & concurrence

Hive n'offre pas de transaction multi-box ; les garanties sont obtenues par **ordre d'écriture**, **validation préalable** et **sérialisation**.

| ID | Opération | Garantie | Algorithme |
| :--- | :--- | :--- | :--- |
| TX-01 | Persistance des horaires | Atomicité par mois ; jamais d'écrasement par du partiel (INV-03) | 1) valider chaque mois en mémoire ; 2) `put` un `PrayerCacheModel` par mois valide ; 3) une erreur d'écriture d'un mois n'annule pas les autres et est journalisée (debug) ; 4) `cachedAt = now` du lot. |
| TX-02 | Chargement prières | Single-flight | `Future? _inFlight` par district ; un 2ᵉ appel réutilise le futur en cours. |
| TX-03 | Replanification des notifications (**correction DEF-03**) | Sérialisation + coalescence | `NotificationScheduler` possède une file à 1 place : si une planification tourne, la demande suivante est **mémorisée** (la plus récente gagne) et exécutée à la fin ; jamais deux `cancelAll()` concurrents. |
| TX-04 | Fenêtre de planification (**correction DEF-02**) | Couverture continue | La source de planification est l'union triée et dédupliquée des mois en cache `≥ mois courant` (`readCachedMonthsFrom`), bornée à `now + 30 jours` (Android ; plafond système de ~500 alarmes : 30 j × 6 × 2 = 360 max). |
| TX-05 | Changement de district | Cohérence UI/notifications/widgets | 1) `SettingsRepository.update` ; 2) invalider le provider de l'ancien district ; 3) TX-03 avec les données en cache du nouveau district (vides ⇒ `cancelAll` + `clear` persistante) ; 4) après premier chargement réseau ⇒ TX-03 + push widgets. |
| TX-06 | Changement de langue | Cohérence textes | 1) update `langue` **et** `hadithLangue` dans le même `put` ; 2) recréer le canal persistant localisé ; 3) TX-03 ; 4) push widgets (`language_code`). |
| TX-07 | Favori Coran | Unicité par `verseKey` | lire → normaliser (dédupe) → toggle → écrire la liste entière en un `put`. Le favori stocke la traduction **de la langue courante** + `lang` (**correction DEF-06**). |
| TX-08 | Fichier audio | INV-11 | écrire `{NNN}.mp3.part` → valider taille ≥ 1024 o + signature MP3 → `rename` atomique ; échec ⇒ supprimer `.part`. **Correction DEF-14** : il n'existe plus de téléchargement Dart ; tout téléchargement (même d'une seule sourate) passe par la file native, qui seule écrit les fichiers et applique « Wi-Fi uniquement ». Un nouveau lot pendant une file, ou la suppression d'une sourate que la file contient, est refusé (`DOWNLOAD_CONFLICT`). |
| TX-09 | LRU sourates | Borne 18 | voir PRD §5.12 ; ordre et contenu écrits dans cet ordre : contenu (`quran_content_cache`) puis ordre LRU (`quran_cache`). Au démarrage, l'ordre est reconstruit depuis les clés si incohérent. |
| TX-10 | Contrôles média (**correction DEF-04**) | Un seul propriétaire | `QuranAudioHandler` expose `claimControls(owner, callbacks)` / `releaseControls(owner)` ; seul le mode en lecture active réclame les contrôles ; `release` n'a d'effet que si `owner` est le propriétaire courant. |
| TX-11 | Favoris hadith en `PageView` (**correction DEF-05**) | Bonne clé | chaque page reçoit son propre `(edition, collectionName)` issu de l'élément affiché. |

---

## 6. Tâches de fond, hors ligne & stockage

| Mécanisme | Déclencheur | Politique |
| :--- | :--- | :--- |
| Retry horaires | Échec réseau | Timer unique 5 min, annulé au succès ; reprogrammé à chaque échec. |
| Reconnexion | `connectivity_plus` → tout type ≠ `none` | Rechargement forcé si `no_data` ou non `fresh`. |
| Horloge applicative | `Timer.periodic(1 min)` + `refresh()` manuel | Recrée le chargeur de mois au changement de mois. |
| Compte à rebours | `Timer.periodic(1 s)` limité au widget visible | Annulé au `dispose`. |
| Notifications planifiées | TX-03/TX-04 | `exactAllowWhileIdle` si autorisé, sinon `inexactAllowWhileIdle` ; restaurées au boot par le plugin. |
| Notification persistante | Alarme native `next + 2 s` | Restaurée sur boot / mise à jour / changement d'heure ou de fuseau. |
| Widgets | Alarme native `min(next + 2 s, minuit Istanbul + 2 s)` + 30 min | Annulée si aucun widget. |
| Téléchargements Coran | WorkManager (Android) | Contraintes `UNMETERED` (Wi-Fi uniquement) ou `CONNECTED` ; `requiresStorageNotLow` ; reprise HTTP `Range` (206) sinon redémarrage à 0 ; nouvelle session UUID à chaque `start` ; polling Dart 700 ms **uniquement quand l'écran de téléchargements est monté ou que le statut ∈ {queued, running, waiting_wifi}** (correction DEF-15 incluse dans la slice de découpage). Définition « Wi-Fi » unifiée Dart/natif : `wifi ∨ ethernet` ⇔ réseau non facturé. |
| Audio | `audio_service` foreground (mediaPlayback) | `androidStopForegroundOnPause: false` ; buffer min 10 s / max 30 s. |
| Hadith (**correction DEF-16**) | Ouverture d'un recueil | `hadith_cache` devient un `LazyBox<String>` (même nom de box, même format de clé et de valeur) : seule l'édition demandée est chargée en mémoire. |
| Mise à jour | Montage de l'accueil | 1 appel par lancement de process. |

---

## 7. Gestion d'erreurs (synthèse)

- Hiérarchie unique `sealed class AppException` (code stable + paramètres), sous-types `ApiException` (réseau) et `DomainException` (règles), décrite dans [ERROR_CATALOG.md](./ERROR_CATALOG.md).
- Les repositories traduisent toute exception technique (Dio, Hive, `PlatformException`, `FormatException`) en `AppException` ; **aucun `DioException` ne traverse la couche `data/`**.
- La couche `presentation/` mappe `AppException.code` → clé ARB via `errorMessage(l10n, exception)` (un seul point de mapping, `core/api/error_messages.dart`).
- Démarrage (**correction DEF-18**) : `FlutterError.onError` et `PlatformDispatcher.instance.onError` installés en tout premier dans `bootstrap()` ; en release, journalisation locale minimale (aucun envoi réseau).

---

## 8. Spécification des variables d'environnement (synchronisée avec `.env.example` et `env/example.json`)

| Variable | Portée | Obligatoire | Exemple | Description |
| :--- | :--- | :---: | :--- | :--- |
| `QURAN_API_KEY` | Build Flutter (`--dart-define-from-file`) | Non (features Coran en ligne désactivées si vide) | `replace-with-your-quran-com-token` | Jeton `X-Auth-Token` de api.quran.com |
| `PRAYER_API_BASE_URL` | Build Flutter | Non | `https://api-diyanet-horaires.vercel.app` | Base du proxy (défaut = valeur ci-contre) ; permet de pointer un proxy local `http://10.0.2.2:3000` en debug |
| `ANDROID_KEYSTORE_PATH` | `android/key.properties` (`storeFile`) | Release uniquement | `muslim_release.jks` | Chemin du keystore relatif à `android/app/` |
| `ANDROID_KEYSTORE_PASSWORD` | `key.properties` (`storePassword`) | Release uniquement | `change-me` | Mot de passe du keystore |
| `ANDROID_KEY_ALIAS` | `key.properties` (`keyAlias`) | Release uniquement | `muslim` | Alias de la clé |
| `ANDROID_KEY_PASSWORD` | `key.properties` (`keyPassword`) | Release uniquement | `change-me` | Mot de passe de la clé |

Les quatre variables `ANDROID_*` sont documentées sous ce nom pour la lisibilité ; elles sont **physiquement** stockées dans `android/key.properties` (gitignoré) sous les clés indiquées. Un build release sans `key.properties` **doit échouer** (aucune signature debug en release).
