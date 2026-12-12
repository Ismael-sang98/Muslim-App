# PROD_CONFIG — Matrice de durcissement avant publication

> À dérouler **intégralement** dans la slice finale et **avant chaque release** GitHub. Statuts : ⬜ à faire · ✅ conforme · ⚠️ risque accepté (justification obligatoire) · ❌ bloquant.
> Plateforme : APK Android signé distribué via GitHub Releases (pas de Play Store dans cette roadmap) + proxy Vercel.

---

## 1. Sécurité applicative & zéro fuite de secret

| ID | Point de contrôle | Risque dev/démo | Action production obligatoire | Statut |
| :--- | :--- | :--- | :--- | :---: |
| SEC-01 | Clé quran.com hors du dépôt | Clé commitée dans un `.dart` | `git log -p -S '<préfixe de clé>'` vide ; `env/prod.json` gitignoré ; seul `env/example.json` (clé vide) est suivi | ✅ historique vide, seul `env/example.json` suivi |
| SEC-02 | Clé quran.com dans l'APK | Extractible par décompilation | ⚠️ Accepté (pas de backend) : clé à quota limité, régénérable sur quran.com en cas d'abus ; documenté dans l'ADR 0001 §2.4 | ⚠️ |
| SEC-03 | Build release sans clé | Coran en ligne cassé silencieusement | Vérifier `AppEnv.hasQuranApiKey == true` dans l'APK release (écran Coran chargé) | ✅ clé présente dans le binaire ; recette 2026-12-13 : sourate non mise en cache (Ali 'Imran) chargée en ligne avec traduction sur l'APK release |
| SEC-04 | Keystore & mots de passe | Keystore commité / perdu | `android/key.properties`, `*.jks` gitignorés et absents de l'historique ; **sauvegarde chiffrée hors machine** du keystore (perte = impossibilité de mettre à jour l'app) | ⏳ fichiers gitignorés, absents de l'historique ; sauvegarde hors machine à confirmer |
| SEC-05 | Signature release | APK signé debug | Release échoue sans `key.properties` ; `apksigner verify --print-certs` affiche le certificat `muslim` | ✅ 2026-12-13 : `apksigner` v2 OK, certificat `CN=Ismael Sanogo` SHA-256 `20f0d9b8…9b89`, identique à la v2.7.2 ; sans `key.properties` la signature échoue |
| SEC-06 | Logs en release | Fuite de données / bruit | `AppLog` no-op en release ; aucun `print`/`debugPrint` hors `AppLog` (grep) | ✅ |
| SEC-07 | Données sensibles dans les logs | GPS, recherche, clé | Revue grep sur `latitude`, `longitude`, `apiKey`, `X-Auth-Token` dans les appels de log | ✅ |
| SEC-08 | Composants exportés | Surface d'attaque | Exactement 3 composants `exported="true"` (`09_RBAC` ISO-02) | ✅ |
| SEC-09 | PendingIntent | Détournement d'intent | 100 % `FLAG_IMMUTABLE` | ✅ 5/5 |
| SEC-10 | Permissions | Permission superflue | Liste du manifeste = `09_RBAC` §3, aucune permission interdite | ✅ |
| SEC-11 | Trafic clair | Interception | Pas de `usesCleartextTraffic="true"` ; toutes les URL en `https://` (sauf `PRAYER_API_BASE_URL` debug) | ✅ URL audio `http://` de l'API forcées en `https://` (`verseAudioUrl`, test SEC-11) |
| SEC-12 | `allowBackup` | Exfiltration via backup | `android:allowBackup="false"` | ✅ |
| SEC-13 | Mode démo / données factices | Fixtures embarquées | Aucune fixture de `test/` référencée dans `pubspec.yaml` `assets:` ; aucun `kDebugMode`-only écran accessible en release | ✅ assets = logo, silhouette, `villes_turquie.json`, animations, polices |
| SEC-14 | Proxy : entrée validée | Injection / abus | `^\d{1,10}$`, rate-limit 30/min, Helmet actifs (tests `app.test.js` verts) | ⚠️ proxy hors roadmap (DEP-07), non redéployé |

## 2. Intégrité des données, migrations & sauvegardes

| ID | Point de contrôle | Risque | Action obligatoire | Statut |
| :--- | :--- | :--- | :--- | :---: |
| DB-01 | `typeId` Hive 0/1/2 et index `@HiveField` inchangés | Perte des réglages / cache | Diff des modèles Hive vs v2.7.2 = renommages de champs Dart seulement | ✅ diff des modèles Hive vs `v2.7.2` vide |
| DB-02 | Noms et clés de box inchangés | Données orphelines | Comparaison avec `04_DATABASE_SCHEMA.md` §3 | ✅ noms et clés identiques à `v2.7.2` |
| DB-03 | Mise à jour par-dessus v2.7.2 | Régression utilisateurs existants | Installer 2.7.2, créer ville + favoris + téléchargements, mettre à jour ⇒ tout est conservé | ✅ recette Pixel 2026-12-13 (2.7.2 → 2.8.0 par `adb install -r`) : ville, langue, thème, rappel, favori verset, position de lecture, sourate téléchargée, récitateur, permission de notification et widget posé conservés ; `hive_compat_test.dart` |
| DB-04 | `_hadithSchemaVersion` | Cache hadith incompatible | Incrémenté si la forme JSON a changé ; inchangé sinon (passage `LazyBox` seul ⇒ inchangé) | ✅ `2` inchangé (forme JSON identique) |
| DB-05 | Récupération de box corrompue | Crash au démarrage | Test `hive_corruption_test.dart` vert ; jamais de suppression des box utilisateur | ✅ |
| DB-06 | Fichiers générés à jour | Adapter désynchronisé | `build_runner` + `gen-l10n` sans diff (CI) | ✅ `verify.sh` |
| DB-07 | Sauvegarde | Perte de données utilisateur | ⚠️ Accepté : données locales uniquement, `allowBackup=false` (choix de confidentialité) ; documenté dans le README | ⚠️ |

## 3. Stockage & fichiers

| ID | Point de contrôle | Risque | Action obligatoire | Statut |
| :--- | :--- | :--- | :--- | :---: |
| STO-01 | Emplacement audio | Fichiers lisibles par d'autres apps | Stockage interne `applicationSupportDirectory` uniquement | ✅ `filesDir/quran_audio` |
| STO-02 | Validation MP3 | Lecture de HTML d'erreur | Taille ≥ 1024 o + signature ; écriture `.part` puis rename (INV-11) | ✅ ≥ 1024 o + signature MP3, `.part` puis rename |
| STO-03 | Espace disque | Remplissage complet | Réserve 50 MiB + `requiresStorageNotLow` | ✅ réserve 50 MiB + `setRequiresStorageNotLow` |
| STO-04 | Fichiers `.part` orphelins | Fuite d'espace | Nettoyés au prochain `start` et à la suppression | ✅ balayage des `.part` à chaque `start` (ajouté) ; suppression unitaire et totale |
| STO-05 | Taille du cache | Croissance non bornée | LRU 18 sourates ; hadith : éditions limitées aux 8 recueils × langues utilisées | ✅ LRU 18 (`QuranCacheStore`) |

## 4. Intégrations externes & observabilité

| ID | Point de contrôle | Risque | Action obligatoire | Statut |
| :--- | :--- | :--- | :--- | :---: |
| INT-01 | Proxy v1 en ligne | Horaires indisponibles | `GET /api/horaires/mensuel?ville=9541` ⇒ 200, ≥ 395 lignes, mois courant complet | ✅ 2026-12-13 : 200, 403 jours, mois courant complet |
| INT-02 | Changement DOM Diyanet | 503 pour tous | Surveillance : vérification manuelle hebdomadaire ou monitor externe gratuit sur l'endpoint ; procédure de correction du scraper documentée dans le README du proxy | ⏳ procédure côté proxy |
| INT-03 | Quota Vercel / rate-limit | 429 en pic (ex. Ramadan) | Cache CDN `s-maxage=86400` actif ; vérifier les en-têtes `Cache-Control` | ✅ 2026-12-13 : second appel `x-vercel-cache: HIT` (Vercel consomme `s-maxage` et ne renvoie que `public` au client) |
| INT-04 | quran.com | Clé révoquée | Test manuel des 8 endpoints Q1–Q8 avec la clé de production | ✅ recette 2026-12-13 : texte + traduction d'une sourate, verset du jour, audio de sourate téléchargé ; liste exhaustive Q1–Q8 non rejouée |
| INT-05 | jsDelivr hadith-api@1 | Version majeure changée | URL épinglée `@1` ; 1 édition par langue testée | ✅ `hadith-api@1` |
| INT-06 | GitHub Releases | Dialogue de mise à jour cassé | Release contient un asset `.apk` ; `tag_name` = `v<major.minor.patch>` sans suffixe | ✅ `releases/latest` ⇒ `v2.8.0`, asset `Muslim.V2.8.0.apk` |
| INT-07 | Erreurs non capturées | Crash silencieux | `FlutterError.onError` + `PlatformDispatcher.onError` installés (DEF-18) ; aucune télémétrie tierce (choix vie privée) | ✅ `lib/app/error_handlers.dart` |

## 5. Performance & durcissement du binaire

| ID | Point de contrôle | Risque | Action obligatoire | Statut |
| :--- | :--- | :--- | :--- | :---: |
| PERF-01 | R8 | APK volumineux / reflection cassée | `isMinifyEnabled` + `isShrinkResources` ; règles ProGuard conservées (notifications, audio_service, media3, Gson) ; recette audio + notifications sur l'APK release | ✅ R8 + règles ProGuard ; recette 2026-12-13 sur l'APK release : audio (lecture/pause, contrôles média), notification persistante `ProgressStyle`, 200 alarmes planifiées |
| PERF-02 | Obfuscation Dart | Rétro-ingénierie | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` ; symboles archivés avec la release (hors dépôt) | ✅ `--obfuscate --split-debug-info=build/symbols` ; symboles archivés hors dépôt (`namaz_vakti_releases/v2.8.0/symbols`) |
| PERF-03 | Démarrage à froid | Lenteur | Horaires visibles < 1,5 s avec cache (mesure `flutter run --profile`) ; aucune édition hadith chargée au démarrage (DEF-16) | ⏳ mesure profile |
| PERF-04 | Timers | Batterie | Aucun polling actif hors écran de téléchargements (DEF-15) ; horloge 1 min ; compte à rebours 1 s seulement si visible | ✅ polling seulement écran monté ou file active ; compte à rebours suspendu hors onglet visible et app masquée (ajouté, test PERF-04) |
| PERF-05 | Alarmes | Plafond système | ≤ 360 alarmes planifiées + 2 alarmes natives | ✅ fenêtre 30 j × 6 × 2 ≤ 360 |
| PERF-06 | Listes | Jank | `ListView.builder` pour sourates, hadiths, téléchargements | ✅ `.builder` partout ; recherche Coran bornée (≤ 20 versets + 114 sourates) |
| PERF-07 | Taille APK | Téléchargement lourd | APK publié < 40 Mo : `--split-per-abi`, un seul asset arm64 (la mise à jour intégrée télécharge le premier `.apk` de la release ; plusieurs assets risqueraient le mauvais ABI) | ✅ APK arm64 21,9 Mo (`--split-per-abi`, seul l'APK arm64 est publié comme pour la v2.7.2 : la mise à jour intégrée prend le premier `.apk`) |

## 6. Déploiement & rollback

| ID | Étape | Action obligatoire | Statut |
| :--- | :--- | :--- | :---: |
| DEP-01 | Version | `pubspec.yaml` `version: X.Y.Z+N` incrémentée ; `N` strictement croissant (sinon Android refuse la mise à jour). Avec `--split-per-abi`, l'APK arm64 a le `versionCode` 2000 + N : il doit dépasser celui de la release précédente (`aapt2 dump badging`) | ✅ `2.8.0+2` ⇒ `versionCode` 2002 en `--split-per-abi` (arm64 = 2000 + N) > 2001 de la v2.7.2 |
| DEP-02 | Porte qualité | `./scripts/verify.sh` vert + CI verte sur le commit taggé | ✅ `verify.sh` local ; CI verte sur la PR #1 et sur le push du commit fusionné |
| DEP-03 | Build | `flutter clean` puis `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json` ; publier **uniquement** `app-arm64-v8a-release.apk` (renommé `Muslim.VX.Y.Z.apk`) | ✅ 2026-12-13 : `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json` après `flutter clean` ; APK arm64 SHA-256 `4c5d5fac…270d` (build final après ADR 0008 et DEF-24) |
| DEP-04 | Recette | `08_TESTING_STRATEGY.md` §6 complète sur l'APK release | ✅ 2026-12-13 sur le Pixel : mise à jour 2.7.2, mode avion (accueil, sourate en cache, audio téléchargé), clair/sombre, tr/en/fr, widgets, notification. Défauts trouvés et corrigés avant publication : progression des hadiths (ADR 0008), rafraîchissement des widgets (DEF-24) |
| DEP-05 | Tag & release | `git tag vX.Y.Z` ; GitHub Release avec notes (tr/en/fr) et asset `.apk` (+ SHA-256 dans les notes) | ✅ 2026-12-13 : tag `v2.8.0` sur `b60ebe8` (fusion PR #1, CI verte) ; GitHub Release « Version 2.8.0 », notes tr/en/fr + SHA-256, asset unique `Muslim.V2.8.0.apk` (SHA-256 du téléchargement vérifié) |
| DEP-06 | Rollback | Rétrograder la version est **impossible** par mise à jour (versionCode). Procédure : publier `X.Y.(Z+1)` avec correctif ; conserver l'APK et les symboles de chaque release | ✅ procédure documentée |
| DEP-07 | Proxy | Aucun déploiement proxy requis par cette roadmap ; tout déploiement futur : `npm test` vert + vérification INT-01 après `vercel --prod` ; rollback via « Promote previous deployment » Vercel | ✅ aucun déploiement |
| DEP-08 | Documentation | `README.md`, `CLAUDE.md`, `AGENTS.md` à jour (commandes de build, onglets, secrets) | ✅ README/CLAUDE/AGENTS à jour |
