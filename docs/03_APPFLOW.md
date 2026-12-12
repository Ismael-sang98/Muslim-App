# 03 — Parcours, navigation & machines à états

> Pas de routeur : `MaterialApp(home:)` + `MainShell` (barre de navigation custom) + `Navigator.push(MaterialPageRoute)`. Les IDs d'écran ci-dessous sont les **noms canoniques** à utiliser pour les classes (`<Id>Screen`).
>
> ⚠️ Ordre réel des onglets (vérifié dans `main.dart`) : **0 Accueil · 1 Coran · 2 Découvrir · 3 Réglages**. La mention « Home, Hub, Quran, Settings » de l'ancien `CLAUDE.md` est erronée et sera corrigée en phase 4.

---

## 1. Carte des écrans

### 1.1 Racine
| ID | Accès | Rôle | Entrée | Sortie |
| :--- | :--- | :--- | :--- | :--- |
| `Onboarding` | état `onboarding` (`villeId == ''`) | Choix du district | Lancement | Enregistrement du district ⇒ `MainShell` (remplacement réactif, sans `push`) |
| `MainShell` | état `ready` | Conteneur des 4 onglets | Lancement / fin d'onboarding | — |

### 1.2 Onglets (`activeTabProvider` : 0..3)
| Index | ID | Icône | Rôle | Destinations |
| :---: | :--- | :--- | :--- | :--- |
| 0 | `PrayerHome` (ex-`HomeScreen`) | `home_rounded` | Horaires, compte à rebours, verset du jour | `Qibla` (push), `SurahReader` au verset du jour (push), dialogue `AppUpdate` |
| 1 | `QuranHome` (ex-`QuranScreen`) | `auto_stories` | Sourates, cüz, recherche, reprise | `SurahReader`, `QuranFavorites`, `QuranAudio` (push) |
| 2 | `Hub` | `menu_open` | Découvrir | `Calendar`, `HadithHome` (push) |
| 3 | `Settings` | `settings_rounded` | Réglages | `About` (push), sheets province/district |

### 1.3 Écrans secondaires
| ID | Parent | Paramètres | Rôle | Feuilles / dialogues |
| :--- | :--- | :--- | :--- | :--- |
| `Qibla` | `PrayerHome` | — | Boussole Qibla | — |
| `SurahReader` (ex-`SurahScreen`) | `QuranHome`, `QuranFavorites`, `PrayerHome` | `chapter`, `targetVerseNumber?` | Lecture + audio verset | Sheet actions verset (favori, copier ×2), sheet récitateur ; `pushReplacement` vers la sourate suivante quand l'audio y passe |
| `QuranFavorites` | `QuranHome` | — | Versets favoris | — |
| `QuranAudio` | `QuranHome` | — | Lecteur sourate complète | Dialogue de suppression (appui long sur une sourate téléchargée) ; sheet des récitateurs ; push `QuranDownloads` |
| `QuranDownloads` | `QuranAudio` | — | Gestion hors ligne | Dialogue de confirmation (taille), dialogue « tout supprimer » |
| `Calendar` | `Hub` | — | Calendrier mensuel | Sheet `DayDetail` |
| `HadithHome` (`HadithScreen`, ouvert par `openHadithHome`) | `Hub` | `initialCollection?`, `initialQuery?` | Recueils, sections, recherche, favoris | Sheet choix de recueil, sheet actions hadith |
| `HadithDetail` | `HadithHome` | `items`, `initialIndex`, `collection` | Lecture page à page | Sheet taille de police |
| `About` | `Settings` | — | Informations | Liens externes (GitHub, mailto) |

---

## 2. Machines à états

### 2.1 `PrayerDataState` (par district)
```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> Error_NoCity: villeId vide
  Loading --> Loaded: cache valide trouvé
  Loading --> Fetching: aucun cache valide
  Loaded --> Fetching: cache non fresh OU refresh forcé OU reconnexion
  Fetching --> Loaded: succès (≥1 mois complet) / TX-01 + TX-03
  Fetching --> Loaded: échec ET cache présent / retry 5 min
  Fetching --> Error_NoData: échec ET aucun cache / retry 5 min
  Error_NoData --> Fetching: retry 5 min OU reconnexion OU pull-to-refresh
  Error_NoCity --> [*]: district choisi (nouveau provider)
```
| Transition | Acteur / événement | Effets de bord |
| :--- | :--- | :--- |
| Loading → Loaded | Lecture cache | TX-03 (si `cachedAt` non encore planifié), push widgets |
| Fetching → Loaded (succès) | Réponse proxy validée | TX-01 persistance, annulation du timer retry, TX-03, push widgets |
| * → Fetching | `refreshIfNeeded`, reconnexion, pull-to-refresh, timer | Single-flight TX-02 |
**Interdites** : `Error_NoData → Loaded` sans passer par `Fetching` ; `Loaded → Error_NoData` (un cache valide n'est jamais retiré de l'écran par un échec réseau) ; écriture du cache depuis `Fetching` avec un mois invalide.

### 2.2 `OnboardingFlow`
```mermaid
stateDiagram-v2
  [*] --> Splash
  Splash --> CitySelection: tap COMMENCER
  CitySelection --> CitySelection: province choisie (district remis à null — DEF-01)
  CitySelection --> CitySelection: GPS → province(+district) détectés / erreur snackbar
  CitySelection --> Completing: Continuer (district ≠ null)
  Completing --> [*]: updateCity ⇒ MainShell ; puis permissions notification + batterie
```
**Interdites** : `CitySelection → Completing` sans district ; conserver un district qui n'appartient pas à la province sélectionnée ; retour arrière depuis `Completing`.
**Correction de l'ordre des permissions** : les demandes de permission sont lancées par `MainShell` au premier affichage (flag `pendingOnboardingPermissions` en mémoire), et non plus après la destruction de l'écran d'onboarding.

### 2.3 `NotificationScheduler` (TX-03)
```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Scheduling: request(schedule)
  Scheduling --> Scheduling_PendingRerun: request(schedule') pendant l'exécution
  Scheduling_PendingRerun --> Scheduling_PendingRerun: request(schedule'') (remplace schedule')
  Scheduling --> Idle: terminé
  Scheduling_PendingRerun --> Scheduling: terminé ⇒ exécuter la dernière demande
```
**Interdites** : deux exécutions simultanées ; perte de la dernière demande.

### 2.4 `QiblaStatus`
```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> NoSensor: pas de boussole
  Loading --> ServiceDisabled: localisation désactivée
  Loading --> PermissionRationale: permission non accordée, pas encore demandée sur cet écran
  PermissionRationale --> Loading: tap Continuer (dialogue système)
  Loading --> PermissionDenied: refus après le dialogue
  Loading --> PermissionDeniedForever: refus définitif
  Loading --> Ready: position obtenue
  Loading --> ReadyApproximate: timeout + dernière position connue
  Loading --> Unavailable: timeout sans position
  PermissionDenied --> Loading: tap Accorder (dialogue) / resume (revérifie sans dialogue)
  PermissionDeniedForever --> Loading: resume (après réglages)
  ServiceDisabled --> Loading: resume
  Unavailable --> Loading: Réessayer / resume
  Ready --> Ready: heading mis à jour (aligned ↔ notAligned, haptique à l'entrée)
```
**Interdites** : sortir de `NoSensor` (une erreur du flux boussole y mène aussi) ; afficher un cap sans position ; ouvrir le dialogue de permission sans action de l'utilisateur. Ordre des vérifications : capteur ⇒ service ⇒ permission ⇒ position. Un contrôle dépassé par un plus récent (réessayer, resume) abandonne son résultat (`QiblaNotifier`).

### 2.5 `AudioPlaybackOwner` (TX-10)
```mermaid
stateDiagram-v2
  [*] --> None
  None --> VerseMode: lecture verset
  None --> FullSurahMode: lecture sourate complète
  VerseMode --> FullSurahMode: lecture sourate (stop verset, claimControls)
  FullSurahMode --> VerseMode: lecture verset (stop sourate, claimControls)
  VerseMode --> None: stop / fin (après 114)
  FullSurahMode --> None: stop / fin de file
```
États internes de chaque mode : `idle → loading → playing ⇄ paused → completed | error`.
**Interdites** : deux modes en lecture simultanée ; un mode non propriétaire qui modifie ou libère les contrôles de la notification média (DEF-04).

### 2.6 `DownloadQueueStatus` (natif, persistant)
```mermaid
stateDiagram-v2
  [*] --> idle
  idle --> queued: start (réseau OK)
  idle --> waiting_wifi: start (wifiOnly ∧ réseau facturé)
  waiting_wifi --> running: Wi-Fi disponible
  queued --> running: worker démarré
  running --> paused: pause (UI ou notification)
  running --> waiting_wifi: perte Wi-Fi (wifiOnly)
  running --> error: échec fichier
  running --> complete: tous les fichiers valides
  paused --> queued: resume
  error --> queued: resume
  running --> idle: cancel
  paused --> idle: cancel
  waiting_wifi --> idle: cancel
  complete --> queued: nouveau start
  error --> idle: cancel
```
**Interdites** : `complete → running` sans nouveau `start` (nouvelle session UUID) ; un worker d'une session antérieure qui écrit l'état.

### 2.7 `HadithEditionState`
```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> Loaded: cache valide
  Loading --> Fetching: pas de cache / cache corrompu (supprimé)
  Fetching --> Loaded: succès (usedFallback si édition eng)
  Fetching --> Error: échec
  Error --> Fetching: Réessayer
  Loaded --> Fetching: pull-to-refresh
  Loaded --> Loading: changement de recueil ou de langue
```

### 2.8 `AppUpdateCheck`
`Idle → Checking → (NoUpdate | UpdateAvailable → DialogShown → {Later | OpenedDownload}) | Failed(silent)` ; une seule vérification par process.

---

## 3. Diagrammes de séquence critiques

### 3.1 Démarrage à froid
```mermaid
sequenceDiagram
  participant OS as Android
  participant M as main()/bootstrap
  participant H as HiveService
  participant N as NotificationService
  participant A as AudioService
  participant UI as NamazVaktiApp
  OS->>M: launch
  M->>M: ensureInitialized + error handlers (DEF-18)
  M->>M: tz init, local = Europe/Istanbul
  M->>H: init() (adapters 0,1,2 ; boxes ; LRU ; schema hadith)
  M->>H: settings vides ? langue = locale appareil ∈ {tr,en,fr} sinon tr
  M->>N: init() (canaux prayer_channel, prayer_persistent)
  M->>A: initializeQuranAudioService()
  M->>UI: runApp(ProviderScope)
  UI->>UI: villeId vide ? Onboarding : MainShell
```

### 3.2 Chargement des horaires et planification
```mermaid
sequenceDiagram
  participant UI as PrayerHome
  participant P as PrayerDataNotifier
  participant R as PrayerTimesRepository
  participant X as Proxy Diyanet
  participant S as NotificationScheduler
  participant W as HomeWidgetBridge
  UI->>P: watch(districtId)
  P->>R: readCachedMonth(id, YYYY-MM)
  alt cache valide
    R-->>P: MonthlyPrayerSchedule
    P-->>UI: Loaded(freshness)
    P->>S: request(readCachedMonthsFrom(id, YYYY-MM))
  end
  opt cache absent ou non fresh
    P->>R: fetchAndCache(id) [single-flight]
    R->>X: GET /api/horaires/mensuel?ville=id
    X-->>R: 200 {horaires[≈403]}
    R->>R: completePrayerSchedulesByMonth → put mois valides (TX-01)
    R-->>P: mois persistés
    P-->>UI: Loaded(fresh)
    P->>S: request(…) (TX-03/TX-04)
  end
  S->>S: cancelAll → schedule ≤ 30 j (rappel + à l'heure) → sync persistante
  UI->>W: push(prayer_schedule_json, p_*_time…)
```

### 3.3 Changement de district (TX-05)
```mermaid
sequenceDiagram
  participant U as Utilisateur
  participant SS as Settings
  participant SR as SettingsRepository
  participant P as PrayerDataNotifier(old/new)
  participant S as NotificationScheduler
  U->>SS: choisit province → district
  SS->>SR: update(villeId, villeNom, villeProvinceNom)
  SS->>P: invalidate(oldId)
  SS->>S: request(cache du nouveau district ou vide)
  Note over S: vide ⇒ cancelAll + clear persistante
  P->>P: new(newId) : Loading → Fetching → Loaded
  P->>S: request(nouvelles données)
```

### 3.4 Rafraîchissement natif d'un widget (sans Flutter)
```mermaid
sequenceDiagram
  participant AM as AlarmManager
  participant RCV as PrayerWidgetUpdateReceiver
  participant WP as WidgetPrayers.kt
  participant WG as WidgetProviders
  AM->>RCV: UPDATE_PRAYER_WIDGETS (next+2s ou minuit+2s)
  RCV->>WP: lire prayer_schedule_json (Istanbul)
  WP-->>RCV: prochaine prière (jour/mois suivant inclus)
  RCV->>WG: updateAppWidget ×2
  RCV->>AM: reprogrammer min(next+2s, minuit+2s)
```

### 3.5 Téléchargement par lot
```mermaid
sequenceDiagram
  participant U as Utilisateur
  participant D as QuranDownloads
  participant C as DownloadController
  participant K as QuranDownloadManager (Kotlin)
  participant WM as WorkManager
  U->>D: sélection + Télécharger
  D->>U: dialogue (taille estimée)
  U->>D: confirmer
  D->>C: startBatch(entries, wifiOnly)
  C->>K: start{entries, wifi_only, labels}
  K->>K: espace ≥ Σ + 50 MiB ?
  alt insuffisant
    K-->>C: insufficient_storage(required, available)
  else
    K->>WM: enqueue(REPLACE, UNMETERED|CONNECTED)
    K-->>C: queued | waiting_wifi
    loop par fichier
      WM->>K: worker : Range resume → .part → validation → rename
    end
    K-->>C: getState (poll 700 ms tant qu'actif) → complete
  end
```

### 3.6 Récupération d'erreur hors ligne
```mermaid
sequenceDiagram
  participant P as PrayerDataNotifier
  participant NET as Connectivity
  P->>P: Fetching échoue (NET_OFFLINE)
  P->>P: Loaded(cache, aging/stale) + timer 5 min
  NET-->>P: connectivité rétablie
  P->>P: refresh forcé → Fetching → Loaded(fresh)
```
