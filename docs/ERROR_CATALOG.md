# ERROR_CATALOG — Registre des erreurs

> Une erreur = **un code stable** (`SCREAMING_SNAKE_CASE`, anglais) + un **message localisé** (clé ARB) + une **stratégie de récupération**. Les codes ne changent jamais une fois publiés. Les messages affichés passent exclusivement par `errorMessage(l10n, AppException)` (`core/api/error_messages.dart`).

---

## 1. Enveloppe d'erreur typée (Dart)

```dart
/// Racine unique de toutes les erreurs métier/techniques franchissant la couche data/.
sealed class AppException implements Exception {
  const AppException(this.code, {this.params = const {}, this.cause});
  final AppErrorCode code;              // enum, cf. §2
  final Map<String, Object> params;     // ex. {'status': 502} ou {'required': '170 MB'}
  final Object? cause;                  // exception d'origine (jamais affichée, jamais loggée en release)
}

final class ApiException extends AppException { … }        // réseau / HTTP / payload
final class StorageException extends AppException { … }    // Hive, fichiers
final class DeviceException extends AppException { … }     // permissions, capteurs, canaux natifs
final class DomainException extends AppException { … }     // règles métier violées
```
- La classe `ApiException` legacy (`NetworkException`, `ServerException`, `BadRequestException`, `ApiTimeoutException`, `CacheException`, `DiyanetStructureException`) est **migrée** vers cette hiérarchie ; le mapping 1:1 est donné dans la colonne *Legacy*.
- Équivalent « HTTP status » côté app mobile : colonne **Gravité** — `BLOCKING` (l'écran ne peut rien afficher), `DEGRADED` (contenu en cache/approximatif affiché + bandeau), `TRANSIENT` (snackbar), `SILENT` (journal debug uniquement).

---

## 2. Registre

### 2.1 Réseau & API (`ApiException`)
| Code | Legacy | Gravité | Message utilisateur (clé ARB → FR) | Déclencheur / récupération |
| :--- | :--- | :---: | :--- | :--- |
| `NET_OFFLINE` | `NetworkException` | DEGRADED si cache, sinon BLOCKING | `errorNoInternet` → « Pas de connexion internet. Vous êtes hors ligne. » | `DioExceptionType.connectionError`. Afficher le cache ; recharger au retour de connectivité ; retry auto 5 min (prières). |
| `NET_TIMEOUT` | `ApiTimeoutException` | idem | `errorTimeout` → « La requête a expiré. Veuillez réessayer. » | Timeouts Dio **ou HTTP 504 du proxy** (DEF-09). Bouton Réessayer. |
| `NET_SERVER` | `ServerException(code)` | idem | `errorServer` → « Erreur serveur ({code}). » | HTTP ≥ 500 (hors 503/504 proxy) ou autre ≥ 400 non listé. Retry auto 5 min. |
| `NET_BAD_REQUEST` | `BadRequestException` | BLOCKING | `serverError` → « Erreur serveur. Veuillez réessayer. » | HTTP 400 proxy (districtId invalide — ne devrait jamais arriver). Journaliser ; proposer de re-sélectionner la ville. |
| `NET_RATE_LIMITED` | — (nouveau) | TRANSIENT | `errorRateLimited` → « Trop de requêtes. Nouvel essai dans quelques minutes. » | HTTP 429 proxy. Retry auto 5 min, pas de retry manuel immédiat. |
| `DIYANET_STRUCTURE_CHANGED` | `DiyanetStructureException` | DEGRADED si cache, sinon BLOCKING | `errorDiyanetStructure` → « La source officielle a changé. Une mise à jour est nécessaire. » | HTTP 503 proxy. Alerte mainteneur (corriger le scraper). |
| `PRAYER_INVALID_PAYLOAD` | `BadRequestException('Réponse API invalide')` | DEGRADED/BLOCKING | `errorLoadingData` → « Erreur lors du chargement des données » | `success != true`, `horaires` absent, ou **aucun mois complet** après validation. Ne jamais écraser le cache. |
| `QURAN_KEY_MISSING` | — (nouveau) | DEGRADED | `errorQuranUnavailable` → « Le contenu du Coran en ligne est indisponible dans cette version. » | `AppEnv.hasQuranApiKey == false`. Contenu en cache utilisable ; pas d'appel réseau. |
| `QURAN_KEY_REJECTED` | `ServerException(401/403)` | DEGRADED | `errorQuranUnavailable` | HTTP 401/403 quran.com. Journaliser ; contenu en cache. |
| `QURAN_PAYLOAD_INVALID` | `CacheException` | DEGRADED/BLOCKING | `loadingError` → « Erreur de chargement » | Chapitres ou versets ne passant pas PRD §5.10. Cache invalide supprimé puis refetch. |
| `HADITH_PARSE_ERROR` | `CacheException` | BLOCKING | `loadingError` | JSON d'édition illisible (bloquant, bouton Réessayer). Un `hadithnumber` non entier n'est que **partiel** : l'entrée est ignorée et journalisée, le reste de l'édition s'affiche. |
| `UPDATE_CHECK_FAILED` | — | SILENT | — | Toute erreur GitHub. Aucune UI. |

### 2.2 Stockage (`StorageException`)
| Code | Legacy | Gravité | Message | Déclencheur / récupération |
| :--- | :--- | :---: | :--- | :--- |
| `CACHE_CORRUPT` | `CacheException` | SILENT | — | JSON en cache illisible/invalide ⇒ entrée supprimée, refetch transparent. |
| `CACHE_WRITE_FAILED` | — | SILENT | — | `put` Hive échoue ⇒ données affichées quand même, journalisé (debug). |
| `HIVE_BOX_UNREADABLE` | — | SILENT (cache) / BLOCKING (settings) | `errorStorage` → « Impossible de lire les données de l'application. » | Box corrompue au démarrage (cf. 04 §5). |
| `DOWNLOAD_INVALID_FILE` | — | TRANSIENT | `downloadFailed` → « Échec du téléchargement. Vérifiez votre connexion. » | Fichier < 1024 o ou signature MP3 absente ⇒ `.part` supprimé. |

### 2.3 Appareil & permissions (`DeviceException`)
| Code | Gravité | Message (clé ARB) | Déclencheur / récupération |
| :--- | :---: | :--- | :--- |
| `LOCATION_SERVICE_OFF` | TRANSIENT (onboarding/réglages) · BLOCKING (Qibla) | `locationServiceOff` | Service de localisation désactivé ⇒ bouton ouvrant les réglages de localisation. |
| `LOCATION_PERMISSION_DENIED` | TRANSIENT · BLOCKING (Qibla) | `locationPermissionDenied` / `locationPermissionNeeded` | Refus simple ⇒ bouton « Accorder » relançant la demande. |
| `LOCATION_PERMISSION_DENIED_FOREVER` | TRANSIENT · BLOCKING (Qibla) | `locationOpenSettings` | Refus définitif ⇒ `openAppSettings()`. |
| `LOCATION_UNAVAILABLE` | TRANSIENT · BLOCKING (Qibla) | `locationError` / `qiblaLocationUnavailable` | Timeout position et aucune dernière position ⇒ Réessayer. |
| `LOCATION_APPROXIMATE` | DEGRADED | `qiblaLastKnownLocationWarning` | Dernière position connue utilisée. |
| `CITY_NOT_DETECTED` | TRANSIENT | `cityNotDetected` | Géocodage sans correspondance province ⇒ sélection manuelle. |
| `COMPASS_NO_SENSOR` | BLOCKING (Qibla) | `noMagnetometer` (clé existante réutilisée) | `FlutterCompass.events == null`. Aucune récupération. |
| `NOTIFICATION_PERMISSION_DENIED` | DEGRADED | `permissionDenied` → « Permission de notification refusée » | `POST_NOTIFICATIONS` refusé ⇒ bandeau dans Réglages > Notifications avec lien vers les réglages système. |
| `EXACT_ALARM_DENIED` | DEGRADED | `exactAlarmsDisabled` | `canScheduleExactNotifications() == false` ⇒ bandeau accueil ; planification inexacte. |
| `PLATFORM_CHANNEL_FAILED` | SILENT | — | `PlatformException`/`MissingPluginException` sur un MethodChannel ⇒ repli documenté (TRD §4.1). |
| `AUDIO_UNAVAILABLE` | TRANSIENT | `audioUnavailable` | Aucune URL pour (récitateur, sourate) ⇒ piste sautée en auto-avance. |
| `AUDIO_PLAYBACK_FAILED` | TRANSIENT | `connectionErrorRetry` | Erreur `just_audio` ⇒ lecture arrêtée (mode verset) / piste suivante non tentée. |

### 2.4 Domaine (`DomainException`)
| Code | Gravité | Message | Déclencheur / récupération |
| :--- | :---: | :--- | :--- |
| `PRAYER_NO_CITY` | BLOCKING | `cityNotSelected` → « Aucune ville sélectionnée » | `villeId` vide ⇒ renvoi vers Réglages > Localisation. |
| `PRAYER_NO_DATA` | BLOCKING | `noDataOffline` → « Les horaires sont temporairement indisponibles. La mise à jour automatique continue. » | Ni cache valide ni réseau ⇒ retry auto 5 min + reconnexion. |
| `DOWNLOAD_NO_WIFI` | TRANSIENT | `waitingForWifi` | Lot demandé, Wi-Fi uniquement, réseau facturé : la file est acceptée et attend un réseau non facturé (`DownloadStartOutcome.noWifi`). |
| `DOWNLOAD_INSUFFICIENT_STORAGE` | TRANSIENT | `insufficientStorageForDownloads(required, available)` | PRD §5.13. |
| `DOWNLOAD_FAILED` | TRANSIENT | `downloadFailed` / `downloadPausedAfterError` | Échec réseau d'un fichier ⇒ file en pause, bouton reprendre. |
| `DOWNLOAD_CONFLICT` | TRANSIENT | `downloadAlreadyQueued` → « Cette sourate est déjà en cours de téléchargement. » | Nouveau lot alors qu'une file existe (le `start` natif la remplacerait), ou suppression d'une sourate / de tout pendant que la file la contient (son `.part` disparaîtrait) — DEF-14. |

---

## 3. Règles transverses

1. **Aucun message brut** (`e.toString()`, message Dio, message Kotlin) n'est affiché à l'utilisateur.
2. Les messages legacy en français codés dans `api_exceptions.dart` sont supprimés au profit des clés ARB (INV-06).
3. Toute nouvelle clé ARB introduite ici (`errorRateLimited`, `errorDiyanetStructure`, `errorQuranUnavailable`, `errorStorage`, `downloadAlreadyQueued` — `qiblaNoSensor` est couvert par la clé existante `noMagnetometer`) est ajoutée **dans les 3 ARB** avant usage, avec métadonnées de placeholder dans `app_tr.arb` si nécessaire. Si une clé équivalente existe déjà sous un autre nom, elle est réutilisée et ce catalogue est mis à jour.
4. Erreur `DEGRADED` : le contenu reste affiché ; un bandeau ou badge (`badgeOffline`) informe l'utilisateur.
5. Erreurs non capturées : interceptées par `FlutterError.onError` / `PlatformDispatcher.instance.onError` (`app/error_handlers.dart`) ⇒ code `UNEXPECTED` (SILENT en release, `AppLog` en debug) ; en release, `ErrorWidget.builder` rend un espace vide : l'app n'affiche jamais l'écran rouge.
6. Codes sans message dédié (`SILENT` : `UPDATE_CHECK_FAILED`, `CACHE_CORRUPT`, `CACHE_WRITE_FAILED`, `PLATFORM_CHANNEL_FAILED`, `UNEXPECTED`) : `errorMessage` renvoie le générique `loadingError` s'ils atteignent malgré tout l'UI.
7. `HIVE_BOX_UNREADABLE` sur une box de données utilisateur au démarrage ⇒ `bootstrap()` renvoie l'erreur et `main` affiche `StartupErrorApp` (message `errorStorage`, langue de l'appareil).
