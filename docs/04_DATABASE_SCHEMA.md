# 04 — Schéma de données & persistance

> Moteur : **Hive 2** (clé/valeur, fichiers `.hive` dans le répertoire documents de l'app). Pas de SQL, pas de relations natives : les « relations » ci-dessous sont **logiques** (clés composées). Tous les identifiants listés sont **immuables** (INV-08) — toute modification exige un ADR + une migration dans `HiveService.init()`.
>
> Stockage hors Hive : asset `assets/villes_turquie.json` (lecture seule), fichiers audio `quran_audio/`, SharedPreferences natives (`home_widget`, `persistent_prayer_notification`, `quran_background_downloads`).

---

## 1. Diagramme entité-relation (logique)

```mermaid
erDiagram
  APP_SETTINGS ||--o| DISTRICT : "villeId → District.id"
  PROVINCE ||--|{ DISTRICT : "districts[]"
  DISTRICT ||--o{ PRAYER_CACHE_ENTRY : "key {villeId}_{YYYY-MM}"
  PRAYER_CACHE_ENTRY ||--|{ DAILY_PRAYER_TIMES : "horairesMensuels[]"
  QURAN_CHAPTERS ||--o{ SURAH_CONTENT : "surah_{id}_v3"
  QURAN_CHAPTERS ||--o{ QURAN_FAVORITE : "surahId"
  QURAN_CHAPTERS ||--o| LAST_READ : "surahId"
  CHAPTER_RECITER ||--o{ CHAPTER_AUDIO_FILES : "chapter_audio_files_{reciterId}"
  CHAPTER_AUDIO_FILES ||--o{ AUDIO_FILE_ON_DISK : "quran_audio/{reciterId}/{NNN}.mp3"
  HADITH_EDITION ||--o{ HADITH_FAVORITE : "key {edition}#{number}"
  HADITH_COLLECTION ||--o| HADITH_PROGRESS : "key {collection}"

  APP_SETTINGS { string villeId string villeNom string langue string themeMode map notificationsRaw int minutesAvantRappel string villeProvinceNom string hadithLangue }
  PROVINCE { string province_id string province_nom }
  DISTRICT { string id string nom }
  PRAYER_CACHE_ENTRY { string moisAnnee string villeId datetime cachedAt }
  DAILY_PRAYER_TIMES { string date string dateHijri string imsak string gunes string ogle string ikindi string aksam string yatsi }
  QURAN_FAVORITE { int surahId string surahName int verseNumber string verseKey string arabic string trText }
  HADITH_FAVORITE { string edition string collectionName int number string text string grade }
```

---

## 2. Définition formelle des modèles Hive (adapters)

```dart
@HiveType(typeId: 0)                 // box 'settings', clé 0 — enregistrement unique
class SettingsModel extends HiveObject {
  @HiveField(0) late String villeId;              // districtId Diyanet, '' = onboarding non terminé
  @HiveField(1) late String villeNom;             // nom du district, ex. 'ÜSKÜDAR'
  @HiveField(2) late String langue;               // 'tr' | 'en' | 'fr'
  @HiveField(3) late String themeMode;            // 'light' | 'dark' | 'system'
  @HiveField(4) late Map<dynamic, dynamic> notificationsRaw; // {PrayerKey: bool} ×6
  @HiveField(5) late int minutesAvantRappel;      // 10 | 20 | 30
  @HiveField(6) String? villeProvinceNom;         // nom de province, nullable (données antérieures)
  @HiveField(7) late String hadithLangue;         // DÉPRÉCIÉ : miroir de langue, écrit mais jamais lu
}

@HiveType(typeId: 1)                 // jamais stocké seul : élément de PrayerCacheModel
class HorairesJourModel extends HiveObject {
  @HiveField(0) late String date;       // 'YYYY-MM-DD'
  @HiveField(1) late String dateHijri;  // texte Diyanet, ex. '30 Cemaziyelahir 1448'
  @HiveField(2) late String imsak;      // 'HH:MM'
  @HiveField(3) late String gunes;
  @HiveField(4) late String ogle;
  @HiveField(5) late String ikindi;
  @HiveField(6) late String aksam;
  @HiveField(7) late String yatsi;
}

@HiveType(typeId: 2)                 // box 'prayer_cache', clé '{villeId}_{YYYY-MM}'
class PrayerCacheModel extends HiveObject {
  @HiveField(0) late String moisAnnee;                      // 'YYYY-MM'
  @HiveField(1) late String villeId;
  @HiveField(2) late List<HorairesJourModel> horairesMensuels; // trié, dédupliqué, + 1er jour du mois suivant
  @HiveField(3) late DateTime cachedAt;                     // heure locale appareil
}
```

**Règle de refactoring** : les champs Dart peuvent être renommés en anglais (ex. `villeId` → `districtId`) **à condition** de conserver `@HiveField(n)` ; l'adapter `*.g.dart` est alors régénéré (`dart run build_runner build --delete-conflicting-outputs`). Les modèles `domain/` immuables (`AppSettings`, `DailyPrayerTimes`, `MonthlyPrayerSchedule`) sont distincts des modèles Hive et convertis dans `data/`.

---

## 3. Dictionnaire des données — box par box

### 3.1 `settings` — `Box<SettingsModel>`
| Clé | Champ | Type | Null | Défaut | Contraintes |
| :--- | :--- | :--- | :---: | :--- | :--- |
| `0` | `villeId` | String | non | `''` | `''` ou id présent dans `villes_turquie.json` |
| | `villeNom` | String | non | `''` | nom du district |
| | `langue` | String | non | langue appareil ∈ {tr,en,fr} sinon `'tr'` | ∈ {tr, en, fr} ; valeur inconnue lue ⇒ traitée `tr` |
| | `themeMode` | String | non | `'system'` | ∈ {light, dark, system} ; inconnue ⇒ `system` |
| | `notificationsRaw` | Map | non | `{imsak:true, gunes:false, ogle:true, ikindi:true, aksam:true, yatsi:true}` | exactement les 6 `PrayerKey` ; clé absente lue ⇒ `false` |
| | `minutesAvantRappel` | int | non | `10` | ∈ {10, 20, 30} ; autre valeur lue ⇒ `10` |
| | `villeProvinceNom` | String | **oui** | `null` | nom de province |
| | `hadithLangue` | String | non | = `langue` | toujours réécrit égal à `langue` |
Accès unique : `SettingsRepository.read()` (wrapper de `HiveService.getOrCreateSettings()`), qui crée les défauts si la box est vide.

### 3.2 `prayer_cache` — `Box<PrayerCacheModel>`
| Clé | Format | Valeur | Règles |
| :--- | :--- | :--- | :--- |
| `{villeId}_{YYYY-MM}` | ex. `9541_2026-12` | `PrayerCacheModel` | écrit uniquement si `isPrayerScheduleValidForMonth` (TX-01) ; jamais supprimé automatiquement (taille bornée : ≤ 13 mois × districts visités, ~2 Ko/mois) |
Lecture : `readCachedMonth`, `readCachedMonthsFrom(districtId, monthKey)` (tous les mois `≥ monthKey` du district, triés).

### 3.3 `quran_cache` — `Box<String>` (JSON)
| Clé | Valeur (JSON) | Défaut / règle |
| :--- | :--- | :--- |
| `chapters` | `[{id, name_simple, name_arabic, verses_count, translated_name:{name}, revelation_place}]` ×114 | validé (PRD §5.10) ; invalide ⇒ supprimé |
| `chapters_cached_at` | ISO-8601 | rafraîchissement silencieux si âge ≥ 30 jours |
| `daily_verse` | `{date:'YYYY-MM-DD', verse:{verse_key, text_uthmani, translations[]}}` | 1 tirage / jour local |
| `arabic_font_size` | `"24.0"` | ∈ [16, 40], pas 2 |
| `last_read` | `{surahId:int, surahName:str, verseNumber:int, verseIndex:int}` | `verseIndex = verseNumber − 1` (compat) |
| `favorites` | `[{surahId, surahName, verseNumber, verseKey, arabic, trText, lang?}]` | unique par `verseKey` ; `lang` ajouté par TX-07 (absent ⇒ `'tr'`) ; le champ legacy `trText` contient la traduction de `lang` |
| `selected_reciter` | `"7"` | id de récitation verset |
| `selected_chapter_reciter` | `"{id}"` | absent ⇒ premier récitateur de la liste |
| `chapter_reciters_{lang}` | `[{id, name, translated_name}]` | cache pour repli hors ligne |
| `chapter_audio_files_{reciterId}` | `[{chapter_id, audio_url, file_size, format}]` | cache pour repli hors ligne |
| `full_surah_last_listening_v1` | `{reciter_id, chapter_id, surah_name, reciter_name, position_ms, duration_ms, updated_at_ms}` | `reciter_id > 0`, `chapter_id ∈ [1,114]`, `0 ≤ position_ms ≤ duration_ms` |
| `full_surah_download_queue_v1` | ancienne file Dart (non-Android) | **retirée** (slice 9) : supprimée au démarrage du dépôt si présente |
| `full_surah_download_wifi_only` | `"true"` \| `"false"` | défaut `"true"` |
| `__surah_content_lru_v1` | `[chapterId…]` (plus récent en dernier) | ≤ 18 ids uniques ∈ [1,114] |
| `__surah_evictions_v1` | `"n"` | 0..5 ; à 6 ⇒ compactage + remise à 0 |

### 3.4 `quran_content_cache` — `LazyBox<String>`
| Clé | Valeur | Règles |
| :--- | :--- | :--- |
| `surah_{id}_v3` | `[{verse_key, verse_number, text_uthmani, translations[{resource_id, text}]}]` | ≤ 18 entrées (LRU) ; validé contre `verses_count` |

### 3.5 `hadith_cache` — `Box<String>` → **`LazyBox<String>`** (DEF-16, même fichier)
| Clé | Valeur | Règles |
| :--- | :--- | :--- |
| `__schema__` | `"2"` | si ≠ `_hadithSchemaVersion` au démarrage ⇒ `clear()` de la box puis réécriture |
| `{edition}` ex. `tur-bukhari` | `{metadata:{name}, sections:[{number, name, first, last}], hadiths:[{hadithnumber:int, text, grade?}]}` | pas de TTL ; écrasé par pull-to-refresh |
**Règle** : passer à `LazyBox` ne change pas le format ⇒ pas de bump de schéma (fait en slice 10 : `HiveBoxOpener.lazyCache`, `HiveService.hadithCacheBox` est un `LazyBox<String>`, lu via `HadithCacheStore`). Tout changement de forme JSON ⇒ **incrémenter `_hadithSchemaVersion`** (`"3"`…).

### 3.6 `hadith_favorites` — `Box<String>`
| Clé | Valeur |
| :--- | :--- |
| `{edition}#{number}` | `{edition, collectionName, number:int, text, grade?}` |

**Règle** : une entrée illisible est **ignorée**, jamais supprimée (donnée utilisateur, DEF-18). Un favori garde son `edition` : il se rouvre et se bascule sous cette édition, quelle que soit la langue courante (DEF-05).

### 3.7 `hadith_progress` — `Box<String>`
| Clé | Valeur |
| :--- | :--- |
| `{collection}` ex. `bukhari` | `"{number}"` (dernier hadith consulté, toutes langues) |

### 3.8 Stockage hors Hive
| Emplacement | Contenu | Règles |
| :--- | :--- | :--- |
| `assets/villes_turquie.json` | `[{province_id, province_nom, districts:[{id, nom}]}]` | 81 provinces, 869 districts, ids uniques, 1 « (Merkez) » par province ; régénéré via `npm run generate:cities` du proxy |
| `{applicationSupportDir}/quran_audio/{reciterId}/{NNN}.mp3` (+ `.part`) | MP3 sourate complète | INV-11 ; `NNN` = id sur 3 chiffres |
| SharedPreferences `HomeWidgetPreferences` | clés `home_widget` (TRD §4.2) | écrites par Flutter, lues par Kotlin |
| SharedPreferences `persistent_prayer_notification` | entrées + ville + libellés | écrites par `sync` |
| SharedPreferences `quran_background_downloads` | file, statut, progression, session UUID | écrites par le natif |

---

## 4. Index, clés composées & chemins chauds

| Chemin chaud | Accès | Coût |
| :--- | :--- | :--- |
| Affichage accueil | `prayer_cache.get('{villeId}_{YYYY-MM}')` | O(1), box en mémoire |
| Planification 30 jours | `prayer_cache.keys.where(startsWith('{villeId}_'))` filtrées `≥ monthKey` | O(k), k ≤ ~20 clés |
| Ouverture d'une sourate | `quran_content_cache.get('surah_{id}_v3')` (lazy, disque) | 1 lecture disque |
| Ouverture d'un recueil | `hadith_cache.get(edition)` (lazy après DEF-16) | 1 lecture disque, plusieurs Mo décodés |
| Favori hadith ? | `hadith_favorites.containsKey('{edition}#{n}')` | O(1) |
Contraintes d'unicité : garanties par la forme de la clé (une valeur par clé). Unicité intra-liste (`favorites` Coran) garantie par `normalizeQuranFavorites`.

---

## 5. Ordre d'initialisation & migrations (`HiveService.init`)

1. `Hive.initFlutter()`.
2. `registerAdapter` : `SettingsModelAdapter` (0), `HorairesJourModelAdapter` (1), `PrayerCacheModelAdapter` (2).
3. Ouvrir `settings`, `prayer_cache`, `quran_cache`.
4. `_prepareQuranContentCache` : ouvrir `quran_content_cache` (lazy), reconstruire l'ordre LRU, migrer les anciennes clés `surah_{n}_v3` de `quran_cache` vers la lazy box (18 plus récentes), supprimer les anciennes, compacter si modifié.
5. Ouvrir `hadith_cache` (lazy — après DEF-16), comparer `__schema__` à `_hadithSchemaVersion` (`"2"`), `clear()` si différent.
6. Ouvrir `hadith_favorites`, `hadith_progress`.
7. Créer les réglages par défaut si absents (langue = locale appareil ∈ {tr,en,fr} sinon `tr`).

**Corruption (DEF-18, implémenté en slice 1 par `core/hive/hive_box_opener.dart`)** : si l'ouverture d'une box de **cache** (`quran_cache`, `quran_content_cache`, `hadith_cache`) lève une exception, la box est supprimée du disque (`Hive.deleteBoxFromDisk`) puis rouverte vide (perte de cache acceptable). Pour `settings`, `prayer_cache`, `hadith_favorites`, `hadith_progress` : `CACHE_CORRUPT` journalisé, réouverture avec `crashRecovery: true` (comportement Hive par défaut) — jamais de suppression automatique des données utilisateur. Si la réouverture échoue encore : `HIVE_BOX_UNREADABLE` ⇒ écran bloquant `StartupErrorApp`.

---

## 6. Données de référence & seed

| Donnée | Source | Règle |
| :--- | :--- | :--- |
| Réglages par défaut | `SettingsModel.defaults()` | Créés au 1ᵉʳ lancement uniquement ; jamais réécrits si existants. |
| Référentiel provinces/districts | `assets/villes_turquie.json` | Lecture seule, embarqué dans l'APK. |
| Éditions hadith | `core/config/hadith_editions.dart` | Table constante 3 langues × 8 recueils. |
| Traductions Coran | `AppEnv`/constantes : tr 77, fr 31, en 20 | Constantes compilées. |
| Données de test | `test/fixtures/` (cf. `08_TESTING_STRATEGY.md`) | **Jamais** embarquées dans l'APK ; aucune box n'est pré-remplie en release. |
Il n'existe aucun script de seed destructif ; le seul « reset » utilisateur est la désinstallation (ou l'effacement des données Android).
