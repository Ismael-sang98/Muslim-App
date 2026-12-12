# GLOSSARY — Langage ubiquitaire (DDD)

> **Règle absolue.** Tout **nouveau** code (classe, variable, provider, clé JSON non persistée, nom de fichier, test) DOIT utiliser l'**Identifiant canonique (anglais)** de ce glossaire.
>
> **Exception « Legacy persisté »** : certains identifiants historiques en français/turc sont **gravés dans la persistance Hive, dans le contrat JSON du proxy ou dans les clés `home_widget`/SharedPreferences natives**. Ils restent tels quels **sur le fil et sur disque** (colonne *Identifiant legacy*). Renommer un *champ Dart* d'un modèle Hive est autorisé **uniquement** si l'index `@HiveField(n)` et le `typeId` restent identiques ; renommer une **clé de box, une clé JSON persistée ou une clé native est interdit** sans migration documentée par un ADR.

Les 6 clés de prière (`imsak`, `gunes`, `ogle`, `ikindi`, `aksam`, `yatsi`) sont des **identifiants de domaine officiels Diyanet** : elles sont canoniques telles quelles (pas de traduction anglaise en code).

---

## 1. Termes du domaine

| Terme métier (FR) | Identifiant canonique (EN) | Identifiant legacy (persisté / fil) | Synonymes interdits | Définition stricte |
| :--- | :--- | :--- | :--- | :--- |
| Vakit / temps de prière | `PrayerKey` (enum de 6 valeurs) | `String` `'imsak'…'yatsi'` | `salat`, `namaz`, `prayerType` | L'un des 6 repères horaires quotidiens publiés par Diyanet, dans l'ordre canonique `imsak, gunes, ogle, ikindi, aksam, yatsi`. |
| Imsak | `PrayerKey.imsak` | `'imsak'` | `fajr`, `sabah` | Début de l'aube (fin du suhur). 1ᵉʳ repère du jour. Notifiable. |
| Güneş | `PrayerKey.gunes` | `'gunes'` | `sunrise`, `shuruq` | Lever du soleil. **N'est pas une prière** mais est un repère affiché et notifiable (désactivé par défaut). |
| Öğle | `PrayerKey.ogle` | `'ogle'` | `dhuhr`, `zuhr` | Prière de midi. |
| İkindi | `PrayerKey.ikindi` | `'ikindi'` | `asr` | Prière de l'après-midi. |
| Akşam | `PrayerKey.aksam` | `'aksam'` | `maghrib` | Prière du coucher du soleil. |
| Yatsı | `PrayerKey.yatsi` | `'yatsi'` | `isha` | Prière de la nuit. Dernier repère du jour. |
| Horaires d'un jour | `DailyPrayerTimes` | `HorairesJourModel` (Hive typeId **1**) | `DayTimes`, `PrayerDay` | Les 6 heures `HH:MM` (heure légale Turquie) + date grégorienne `YYYY-MM-DD` + date hégirienne textuelle d'**un** jour pour **un** district. |
| Calendrier mensuel | `MonthlyPrayerSchedule` | `horairesMensuels` (champ de `PrayerCacheModel`) | `monthData`, `calendar` | Liste triée et dédupliquée de `DailyPrayerTimes` d'un mois `YYYY-MM`, **plus** le 1ᵉʳ jour du mois suivant s'il est connu. |
| Clé de mois | `monthKey` | `moisAnnee` | `yearMonth`, `period` | Chaîne `YYYY-MM` (mois sur 2 chiffres). |
| Cache de prières | `PrayerCacheEntry` | `PrayerCacheModel` (Hive typeId **2**), box `prayer_cache`, clé `"{villeId}_{YYYY-MM}"` | `PrayerStore` | Calendrier mensuel validé d'un district, horodaté `cachedAt`. |
| Fraîcheur des données | `DataFreshness` | — | `cacheState` | `fresh` (âge < 24 h), `aging` (24 h ≤ âge < 48 h — nommé `offline` dans le code legacy), `stale` (âge ≥ 48 h). |
| Province (il) | `Province` | `province_id`, `province_nom` (asset `villes_turquie.json`) | `region`, `state`, `city` | L'une des **81** provinces de Turquie. Nom en MAJUSCULES turques. |
| District (ilçe) | `District` | `id`, `nom` (asset) ; `villeId`, `villeNom` (Settings) | `town`, `ville` (en nouveau code) | L'un des **869** districts. Son `id` est **l'identifiant Diyanet** transmis à l'API (`?ville=`). |
| Identifiant de district | `districtId` | `villeId`, `ville_id`, query `ville` | `cityId` | Chaîne numérique `^\d{1,10}$` (ex. `"9541"` = İstanbul). |
| District « Merkez » | `centralDistrict` | `nom` contenant `(Merkez)` | `capital` | District chef-lieu ; chaque province en possède exactement un. Cible de repli de la détection GPS. |
| Prochaine prière | `nextPrayer` | — | `upcomingPrayer` | 1ᵉʳ repère du jour strictement postérieur à `now` ; sinon `imsak` du lendemain ; sinon `null`. |
| Prière courante | `currentPrayer` | — | `activePrayer` | Dernier repère du jour `≤ now` ; `null` avant `imsak`. |
| Compte à rebours | `countdown` | — | `timer`, `remaining` | `nextPrayer.scheduledAt − now`, affiché `HH : MM : SS`, rafraîchi chaque seconde. |
| Rappel | `reminder` | — | `alert`, `preNotification` | Notification déclenchée `reminderMinutes` minutes avant un repère. |
| Délai de rappel | `reminderMinutes` | `minutesAvantRappel` (HiveField 5) | `offset`, `delay` | Entier ∈ {10, 20, 30}. Défaut 10. |
| Notification à l'heure | `atTimeNotification` | — | `adhanNotification` | Notification déclenchée exactement à l'heure du repère. |
| Activation par prière | `prayerNotificationToggles` | `notificationsRaw` (HiveField 4) | `alarms` | Map `PrayerKey → bool` ; pilote **à la fois** rappel et notification à l'heure. |
| Notification persistante | `persistentNextPrayerNotification` | ID `999999`, canal `prayer_persistent` | `ongoingNotification`, `stickyNotif` | Notification Android permanente montrant la prochaine prière + chronomètre décroissant + ville. |
| Widget d'écran d'accueil | `HomeScreenWidget` | `NextPrayerWidgetProvider`, `PrayerTimesWidgetProvider` | `appWidget` | Widget Android natif (2×2 « prochaine prière » ou 3×3 « 6 horaires »). |
| Qibla | `qiblaBearing` | — | `kiblaAngle`, `meccaDirection` | Azimut initial orthodromique (degrés, sens horaire depuis le nord vrai) de l'utilisateur vers la Kaaba. |
| Cap boussole | `heading` | — | `azimuth`, `compassAngle` | Angle magnétique renvoyé par `flutter_compass`. |
| Angle relatif Qibla | `qiblaRelativeAngle` | `qiblaAngle` | — | `(qiblaBearing − heading + 360) mod 360`. |
| Date hégirienne | `HijriDate` | `dateHijri` (texte Diyanet) | `islamicDate` | Date (année, mois 1–12, jour) du calendrier hégirien : Diyanet pour un jour chargé, sinon calcul tabulaire aligné (PRD §5.15). |
| Aligné | `isAligned` | — | `facingQibla` (pour la logique) | `qiblaRelativeAngle < 5 ∨ qiblaRelativeAngle > 355`. |
| Date hégirienne | `hijriDate` | `dateHijri` / `date_hijri` | `islamicDate`, `lunarDate` | Date du calendrier islamique. Source primaire : chaîne fournie par Diyanet ; repli : algorithme tabulaire local. |
| Sourate | `Surah` | `chapter` (API quran.com), `surahId` | `sura`, `chapterNo` (nouveau code) | Chapitre du Coran, id ∈ [1, 114]. |
| Verset (ayet) | `Verse` | `verse_key` `"S:V"`, `verseNumber` | `ayah`, `ayat` | Unité du Coran identifiée par `verseKey = "{surahId}:{verseNumber}"`. |
| Clé de verset | `verseKey` | `verse_key` | `ayahKey` | Chaîne `^\d{1,3}:\d{1,3}$`. |
| Cüz (juz) | `Juz` | — | `part`, `para` | L'une des 30 parties du Coran. |
| Récitateur (verset) | `verseReciter` | `selected_reciter` (défaut `7`) | `qari` | Récitation verset-par-verset de l'API `/recitations`. |
| Récitateur (sourate) | `chapterReciter` | `selected_chapter_reciter` | `qari` | Récitation sourate complète de l'API `/chapter_recitations`. |
| Lecture audio verset | `VerseAudioMode` | `VerseAudioNotifier` (`verseAudioProvider`) | — | Lecture d'un verset à la fois avec enchaînement automatique. |
| Lecture audio sourate | `FullSurahAudioMode` | `FullSurahAudioNotifier` (`fullSurahAudioProvider`) | — | Lecture d'un fichier MP3 par sourate (streaming ou local). |
| Marque-page audio | `FullSurahResumeBookmark` | clé `full_surah_last_listening_v1` | `lastPlayed` | Dernière position écoutée en mode sourate complète. |
| Dernière lecture | `lastRead` | clé `last_read` | `bookmark` | Dernière sourate + verset lus en mode texte. |
| Favori Coran | `QuranFavorite` | clé `favorites` | `bookmark`, `like` | Verset favori, unique par `verseKey`. |
| Verset du jour | `dailyVerse` | clé `daily_verse` | `ayahOfTheDay` | Verset aléatoire tiré **une fois par jour calendaire local** et mis en cache. |
| Téléchargement de sourate | `SurahAudioDownload` | fichier `quran_audio/{reciterId}/{NNN}.mp3` | `offlineAudio` | MP3 d'une sourate complète stocké localement. |
| File de téléchargement | `DownloadQueue` | WorkManager `quran_complete_surah_downloads` / clé `full_surah_download_queue_v1` | `batch` | Ensemble ordonné de téléchargements de sourates. |
| Wi-Fi uniquement | `wifiOnly` | clé `full_surah_download_wifi_only` (défaut `true`) | `unmeteredOnly` | Interdit le téléchargement sur réseau facturé ; « Wi-Fi » = réseau non facturé (Wi-Fi ∨ Ethernet), décidé côté natif uniquement (DEF-14). |
| Recueil de hadiths | `HadithCollection` | `bukhari`, `muslim`, `abudawud`, `ibnmajah`, `nasai`, `tirmidhi`, `qudsi`, `nawawi` | `book` | L'un des 8 recueils supportés. |
| Édition | `HadithEdition` | ex. `tur-bukhari`, `fra-muslim`, `eng-qudsi` | `translation` | Couple (langue, recueil) publié par `fawazahmed0/hadith-api`. |
| Repli anglais | `englishFallback` | `usedFallback` | — | Utilisation de l'édition `eng-*` quand le recueil n'existe pas dans la langue de l'app. |
| Hadith | `Hadith` | `hadithnumber`, `text`, `grade` | `narration` | Entrée d'une édition identifiée par son numéro. |
| Authenticité (grade) | `grade` | `grade`, `grades[]` | `rating` | Premier grade non vide fourni par l'édition (ex. « Sahih »). |
| Section / chapitre de hadith | `HadithSection` | `sections[{number,name,first,last}]` | `chapter` (ambigu avec Coran) | Plage `[first, last]` de numéros de hadith. |
| Favori hadith | `HadithFavorite` | box `hadith_favorites`, clé `"{edition}#{number}"` | — | Hadith favori. |
| Progression hadith | `hadithProgress` | box `hadith_progress`, clé = recueil | `lastHadith` | Dernier numéro consulté par recueil (toutes langues confondues). |
| Hadith du jour | `dailyHadith` | — | — | Hadith Bukhari d'index `dayOfYear mod N`. |
| Page de hadith | `HadithPage` | `(edition, collectionName, hadith)` | — | Un hadith tel qu'affiché par le lecteur, avec sa propre édition (DEF-05). |
| Index de recherche hadith | `HadithSearchIndex` | — | — | Textes d'une édition pré-normalisés (lettres turques repliées, minuscules), construit une fois par édition. |
| Langue de l'app | `appLanguage` | `langue` (HiveField 2) | `locale` (en logique métier), `contentLanguage` | `tr` \| `en` \| `fr`. Pilote **à la fois** l'UI, les traductions du Coran et les éditions de hadith. |
| Langue hadith (legacy) | — (déprécié) | `hadithLangue` (HiveField 7) | — | Copie redondante de `langue`, conservée pour compatibilité Hive. Ne doit plus être lue par du nouveau code. |
| Mode de thème | `themeMode` | `themeMode` (HiveField 3) | `darkMode` | `light` \| `dark` \| `system` (défaut). |
| Réglages | `AppSettings` | `SettingsModel` (Hive typeId **0**), box `settings`, clé `0` | `prefs`, `config` | Unique enregistrement de préférences utilisateur. |
| Onboarding terminé | `isOnboardingComplete` | dérivé : `villeId.isNotEmpty` | `firstLaunchDone` | Vrai dès qu'un district est enregistré. |
| Proxy Diyanet | `PrayerTimesProxy` | `api-diyanet-horaires.vercel.app` | `backend`, `server` | Service Node/Express maîtrisé par le développeur qui scrape `namazvakitleri.diyanet.gov.tr`. |
| Hub « Découvrir » | `HubScreen` | `features/hub` | `explore`, `more` | Onglet donnant accès au Calendrier, aux Hadiths et au hadith du jour. |
| Mise à jour applicative | `appUpdate` | GitHub Releases `Ismael-sang98/Muslim-App` | `upgrade` | Nouvelle version APK publiée sur GitHub et proposée à l'utilisateur. |

---

## 2. Énumérations de domaine

### `PrayerKey` (ordre canonique, index = `prayerIndex`)
| Index | Valeur | Notifiable par défaut | Couleur de bascule |
| :---: | :--- | :---: | :--- |
| 0 | `imsak` | ✅ | `#5E81F4` |
| 1 | `gunes` | ❌ | `#FF9000` |
| 2 | `ogle` | ✅ | `#00BCD4` |
| 3 | `ikindi` | ✅ | `#4CAF50` |
| 4 | `aksam` | ✅ | `#E91E63` |
| 5 | `yatsi` | ✅ | `#9C27B0` |

### `AppLanguage`
`tr` (défaut et repli universel) · `en` · `fr`.

### `ThemeModeSetting`
`light` · `dark` · `system` (défaut ; toute valeur inconnue ⇒ `system`).

### `ReminderMinutes`
`10` (défaut) · `20` · `30`.

### `DataFreshness`
`fresh` (< 24 h) · `aging` (24–48 h ; legacy `offline`) · `stale` (≥ 48 h).

### `PrayerDataErrorReason`
`no_city` (aucun district enregistré) · `no_data` (ni cache valide ni réseau).

### `QiblaStatus`
`loading` · `ready` (cap + `approximate`) · `noSensor` · `locationServiceDisabled` · `permissionRationale` (écran d'explication, ADR 0004) · `permissionDenied` · `permissionDeniedForever` · `locationUnavailable`.

### `DownloadStatus` (natif, SharedPreferences `quran_background_downloads`)
`idle` · `queued` · `waiting_wifi` · `running` · `paused` · `error` · `complete` (+ `insufficient_storage` et `empty`, valeurs de retour de `start` uniquement, jamais persistées).

### `DownloadStartOutcome`
`started` · `noWifi` (accepté, en attente d'un réseau non facturé) · `insufficientStorage` · `empty` · `conflict` (une file existe déjà, DEF-14). Mapping natif : `queued`/`running` ⇒ `started`, `waiting_wifi` ⇒ `noWifi`.

### `HadithCollection`
`bukhari` (défaut) · `muslim` · `abudawud` · `ibnmajah` · `nasai` · `tirmidhi` · `qudsi` · `nawawi`.

### `QuranTranslationId` (quran.com)
`tr → 77` · `fr → 31` · `en → 20` (Saheeh International).
