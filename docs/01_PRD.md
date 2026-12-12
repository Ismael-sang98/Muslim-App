# 01 — PRD : Muslim App (`namaz_vakti`)

| Champ | Valeur |
| :--- | :--- |
| Version produit documentée | **2.7.2+1** (rétro-spécification de l'existant) |
| Plateforme | Android (Flutter). Pas de dossier `ios/` : iOS hors périmètre. |
| Application ID | `com.ismaeldev.muslim` — libellé lanceur « Muslim » |
| Distribution | APK signé publié sur GitHub Releases (`Ismael-sang98/Muslim-App`) |
| Mode SpecForge | Retro-spec + roadmap de **refactoring de la dette technique** |
| Vocabulaire | Voir [GLOSSARY.md](./GLOSSARY.md) — toute divergence de nommage est un défaut |

---

## 1. Vision exécutive & problème

### 1.1 Problème
Les musulmans vivant en Turquie veulent les **horaires officiels de la Diyanet** (et non des horaires calculés par une méthode astronomique générique), être **avertis avant chaque prière même app fermée**, et disposer au même endroit du **Coran (texte, traduction, audio hors ligne)**, des **hadiths** et de la **Qibla** — dans leur langue (turc, anglais ou français), sans compte, sans publicité, et en fonctionnant au maximum **hors connexion**.

### 1.2 Proposition de valeur
1. Horaires **identiques à `namazvakitleri.diyanet.gov.tr`** pour les 869 districts de Turquie.
2. Notifications fiables (alarmes exactes, notification persistante avec compte à rebours natif, widgets auto-rafraîchis sans ouvrir l'app).
3. Coran complet trilingue, lecture audio en arrière-plan, téléchargement des sourates.
4. 8 recueils de hadiths avec repli anglais transparent.
5. Zéro compte, zéro tracking, zéro publicité ; toutes les données utilisateur restent sur l'appareil.

### 1.3 Non-objectifs (hors périmètre explicite)
| Exclu | Justification |
| :--- | :--- |
| Villes hors Turquie, fuseaux autres que `Europe/Istanbul` | Décision produit : **Turquie uniquement** (invariant INV-02). |
| Méthodes de calcul astronomique (MWL, ISNA, Hanafi asr…) | Seule la source Diyanet fait foi. |
| iOS, Web, Desktop | Aucun build cible ; le code iOS existant est toléré mais non maintenu. |
| Comptes utilisateurs, synchronisation cloud, backend propriétaire autre que le proxy | Application 100 % locale. |
| Publicité, achats intégrés, analytics, crash reporting tiers | Respect de la vie privée. |
| Nouvelles fonctionnalités (tesbih, dua, kaza, Ramadan, multi-villes, Play Store) | **Hors de la roadmap actuelle** — à introduire via `spec-evolve` + ADR. |
| Adhan audio complet (son d'appel à la prière) | Les notifications utilisent le son système. |

---

## 2. Personas & rôles

L'application n'a **aucune authentification** ; il existe un seul rôle applicatif : `device_user` (cf. `09_RBAC_PERMISSIONS.md`).

| Persona | Profil | Besoins clés | Modules critiques |
| :--- | :--- | :--- | :--- |
| **Ayşe, pratiquante turcophone** (35 ans, İstanbul) | Prie 5 fois/jour, smartphone Android milieu de gamme, batterie optimisée agressivement par le constructeur. | Rappel 10 min avant, widget sur l'écran d'accueil, aucune configuration complexe. | M1, M2, M3 |
| **Karim, étudiant francophone** (22 ans, Ankara, Erasmus) | Ne parle pas turc, découvre la ville. | Interface et traductions en français, détection GPS de son district, Qibla. | M4, M5, M6, M9 |
| **John, expatrié anglophone** (45 ans, Antalya) | Lit le Coran et les hadiths en anglais, écoute la récitation en voiture. | Audio en arrière-plan, sourates téléchargées hors ligne, Riyad as-Salihin (disponible en anglais seulement). | M10, M11, M12 |
| **Développeur mainteneur** (Ismael Sanogo) | Seul développeur, maintient l'app et le proxy. | Code modulaire testable, déploiement APK simple, détection des changements DOM Diyanet. | Tous + M14 |

---

## 3. Invariants métier globaux (non négociables)

| ID | Invariant | Conséquence vérifiable |
| :--- | :--- | :--- |
| **INV-01** | **Diyanet est l'unique source des horaires.** Aucun horaire n'est calculé ni interpolé localement. | Si un jour est absent des données, la prochaine prière est `null` (jamais inventée). |
| **INV-02** | **Fuseau unique `Europe/Istanbul`** (UTC+3 fixe, sans heure d'été depuis 2016). Les heures Diyanet `HH:MM` sont des heures légales turques. | `tz.local` est forcé à `Europe/Istanbul` au démarrage ; notifications, widgets et alarmes natives utilisent ce fuseau. |
| **INV-03** | **Un cache valide n'est jamais écrasé par des données invalides ou partielles.** | Seuls les mois passant `isPrayerScheduleValidForMonth` sont persistés (§5.3). |
| **INV-04** | **Cache d'abord (offline-first).** Toute donnée déjà validée en cache s'affiche immédiatement, avant toute requête réseau. | Prières, sourates, liste des chapitres, verset du jour, éditions de hadith. |
| **INV-05** | **Une seule langue applicative** (`settings.langue` ∈ {tr, en, fr}) pilote l'UI, les traductions du Coran, les éditions de hadith, les notifications et les widgets. | Aucun sélecteur de langue de contenu séparé. |
| **INV-06** | **Aucune chaîne visible par l'utilisateur n'est codée en dur** : tout passe par les ARB (`lib/l10n/app_{tr,en,fr}.arb`) ou `localized_names.dart` (ou `lookupAppLocalizations` sans `BuildContext`). | Les écarts actuels sont listés comme défauts (§6). |
| **INV-07** | **Toute modification de langue, de district, de délai de rappel ou d'activation de prière entraîne une replanification complète des notifications.** | `NotificationScheduler.request()` est appelé après chaque mutation (sérialisé, coalescent : TX-03). |
| **INV-08** | **Identifiants de persistance immuables** : `typeId` Hive 0/1/2, index `@HiveField`, noms de box, clés de box, clés `home_widget`, noms de MethodChannel et préfixes d'action Android. | Toute évolution passe par un ADR + migration. |
| **INV-09** | **Aucun secret dans Git** : `lib/core/config/quran_config.dart`, `android/key.properties`, `*.jks`. | Vérifié par `.gitignore` + audit `PROD_CONFIG.md`. |
| **INV-10** | **Données utilisateur strictement locales** : aucune donnée personnelle (position GPS, favoris, progression) n'est transmise à un tiers. Seul `districtId` est envoyé au proxy. | La position GPS n'est utilisée que pour le géocodage inverse local (géocodeur plateforme) et le calcul de Qibla. |
| **INV-11** | **Un fichier audio n'est considéré téléchargé que s'il est complet et valide** (≥ 1024 octets + signature MP3) ; l'écriture passe par un fichier `.part` renommé atomiquement. | Aucun `.mp3` corrompu n'est lu. |
| **INV-12** | **Comportement fonctionnel préservé pendant le refactoring** : toute slice de refactoring doit garder le comportement documenté ici, sauf défaut explicitement corrigé (référencé `DEF-xx`). | Tests de non-régression avant/après. |

---

## 4. Modules fonctionnels

### M1 — Horaires de prière (Accueil)
**User stories**
- En tant qu'utilisateur, je vois la date grégorienne, la date hégirienne, ma ville, la prochaine prière avec un compte à rebours à la seconde, et les 6 horaires du jour.
- Je vois l'horaire même sans connexion si l'app a déjà été synchronisée.

**Règles**
1. Si `districtId` est vide ⇒ état erreur `no_city`.
2. Lecture du cache `prayer_cache["{districtId}_{YYYY-MM courant}"]`. S'il est valide (§5.3) ⇒ rendu immédiat.
3. Si le cache est `fresh` (< 24 h) et que le rechargement n'est pas forcé ⇒ **aucun appel réseau**.
4. Sinon appel `GET /api/horaires/mensuel?ville={districtId}` (une seule requête en vol à la fois). Chaque mois **complet** de la réponse est persisté (§5.3).
5. Échec réseau : si aucun cache ⇒ erreur `no_data` ; dans tous les cas **nouvelle tentative automatique après 5 min**.
6. Retour de connectivité (n'importe quel type) ⇒ rechargement forcé si état `no_data` ou données non `fresh`.
7. Le changement de mois (horloge `currentTimeProvider`, tick 1 min) recrée le chargeur pour le nouveau mois.
8. Pull-to-refresh ⇒ rechargement réseau forcé.
9. Retour au premier plan (`resumed`) ⇒ rafraîchir l'horloge, `refreshIfNeeded`, réévaluer la permission d'alarme exacte, replanifier les notifications, pousser les widgets.
10. Liste : repères passés à opacité 0,35 ; repère courant fond orange 85 % ; prochain repère bordure orange 1,5 px.
11. Bandeau orange `#B45309` si les alarmes exactes ne sont pas autorisées ; un tap ouvre l'écran système d'autorisation.
12. Date hégirienne : chaîne Diyanet `dateHijri` ; si vide, repli sur l'algorithme tabulaire (§5.5).
13. Au montage de l'accueil : vérification de mise à jour (M13).

**Cas limites**
- Après `yatsi` du dernier jour du mois : la prochaine prière est l'`imsak` du 1ᵉʳ jour du mois suivant (conservé dans le calendrier mensuel).
- Lendemain absent ⇒ prochaine prière `null` ; le compte à rebours n'est pas affiché.
- Compte à rebours négatif ⇒ `currentTimeProvider.refresh()` recalcule la prochaine prière.

### M2 — Notifications de prière
**User stories**
- Je reçois un rappel `N` minutes avant chaque prière activée, puis une notification à l'heure exacte.
- Je vois en permanence la prochaine prière et le temps restant dans la barre de notification.

**Règles**
1. Canaux : `prayer_channel` (importance haute, son + vibration, nom localisé — DEF-08) ; `prayer_persistent` (importance basse, silencieux, nom localisé, recréé au changement de langue).
2. Chaque planification complète commence par `cancelAll()` puis planifie (`buildNotificationPlan`), pour chaque jour des mois en cache ≥ mois courant dont `prayerTime < now + 30 jours` et chaque `PrayerKey` activée :
   - rappel à `prayerTime − reminderMinutes` s'il est dans le futur ;
   - notification à l'heure à `prayerTime` si elle est dans le futur.
3. Mode `exactAllowWhileIdle` si `canScheduleExactNotifications()`, sinon `inexactAllowWhileIdle`.
4. Identifiants : formule §5.1.
5. Textes localisés via `lookupAppLocalizations(Locale(settings.langue))`. Exemple TR : titre « 🕌 Öğle Vakti », corps « Öğle namazına 10 dakika kaldı » ; à l'heure : « 🕌 Öğle Vakti Girdi » / « Öğle namazının vakti geldi ».
6. Notification persistante (ID `999999`) : toujours active, indépendante des bascules par prière ; synchronisée vers le natif via MethodChannel `namaz_vakti/persistent_notification` (`sync` avec `entries[{title, scheduledAtMillis}]`, `city`, `channelName`, `channelDescription` ; `clear` si vide). `entries` contient aussi les prières déjà passées du jour ; le natif choisit la première entrée `> now`. Titre « {prière} · {heure} » sans emoji, texte = ville. Le natif affiche un chronomètre décroissant (`setWhen`), sur Android 16+ une frise `ProgressStyle` des prières du jour de la prochaine (progression sur la dernière passée, ADR 0007), et programme une alarme à `next + 2000 ms` pour passer à l'entrée suivante. Restaurée sur `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIME_SET`, `TIMEZONE_CHANGED`, `QUICKBOOT_POWERON`.
7. Repli Flutter si le canal natif échoue : `show(999999)` avec corps « {durée} kaldı • {ville} » (§5.6).
8. Déclencheurs de replanification : premier rendu d'un cache, succès réseau, chaque `resumed`, changement de langue, de délai, de bascule, de district (INV-07).
9. Permissions : `POST_NOTIFICATIONS` et exemption d'optimisation batterie demandées à la fin de l'onboarding ; alarme exacte demandée via le bandeau d'accueil.

### M3 — Widgets d'écran d'accueil (Android natif)
1. **Prochaine prière** (2×2, min 110×110 dp) : compte à rebours natif vers la prochaine prière, « {prière} · {heure} », frise des 6 prières du jour de la prochaine prière, ville ; `next_label` = description d'accessibilité ; tap ⇒ ouvre l'app (ADR 0007).
2. **6 horaires** (3×3, min 180×180 dp) : date `d MMMM yyyy` dans la langue stockée, ville, 6 lignes ; prières passées atténuées ; la prochaine prière **du jour** sur pastille orange avec son compte à rebours. Les deux widgets suivent le mode clair/sombre du système.
3. Flutter écrit les clés `home_widget` : `next_label`, `city`, `date`, `language_code`, `prayer_schedule_json` (fusion de tous les mois valides en cache ≥ mois courant pour le district), `p_<key>_name`, `p_<key>_time`.
4. Le calcul de la prochaine prière est refait **nativement** (`WidgetPrayers.kt`, fuseau Istanbul) à partir de `prayer_schedule_json`, ce qui permet le passage de jour et de mois sans lancer Flutter.
5. Auto-rafraîchissement : alarme à `min(prochaine prière + 2 s, prochain minuit Istanbul 00:00:02)` (request code 99119), annulée si aucun widget n'est installé ; plus `updatePeriodMillis` 30 min.
6. Poussée Flutter : au montage de l'accueil, à chaque `resumed`, à chaque changement de prochaine prière. Les erreurs sont avalées (non bloquantes).

### M4 — Onboarding & localisation
1. Langue initiale = langue de l'appareil si ∈ {tr, en, fr}, sinon `tr` (aucune étape de langue dans l'onboarding).
2. Étape 0 — Splash : logo, silhouette de mosquée, bouton « COMMENCER ».
3. Étape 1 — Ville : bouton « Utiliser ma position » ; sélecteur de province puis de district (bottom sheets avec recherche par sous-chaîne insensible à la casse) ; « Continuer » actif uniquement si un district est sélectionné.
4. Étape 2 — Chargement : enregistrement du district (`updateCity`), ce qui bascule automatiquement vers `MainShell` ; puis demande de permission de notification et d'exemption batterie.
5. Détection GPS : algorithme §5.8. Si seule la province est trouvée, ouverture du sélecteur de district. Erreurs (snackbar 3 s) : service désactivé, permission refusée, refus définitif (ouvre les réglages), ville non détectée, erreur générique.
6. Données : asset `assets/villes_turquie.json`, 81 provinces / 869 districts, chaque province a exactement un district « (Merkez) ».

### M5 — Réglages
| Réglage | Valeurs | Défaut | Effet de bord |
| :--- | :--- | :--- | :--- |
| Apparence | `light` / `dark` / `system` | `system` | `MaterialApp.themeMode`, animation 280 ms. |
| Langue | `tr` / `en` / `fr` | langue appareil ou `tr` | Locale UI + contenu ; `hadithLangue` synchronisé ; replanification. |
| Localisation | GPS, province, district | — (obligatoire) | Invalide l'ancien chargeur, `cancelAll`, replanifie si les données du nouveau district sont chargées. |
| Délai de rappel | 10 / 20 / 30 min | 10 | Replanification. |
| Notifications par prière | 6 bascules | tout ✅ sauf `gunes` | Replanification. |
| À propos | — | — | Version du package, source Diyanet, développeur, lien GitHub, contact mail. |

### M6 — Qibla
1. Pré-requis vérifiés dans l'ordre : capteur boussole présent ⇒ service de localisation actif ⇒ permission (demande ; refus ⇒ bouton réessayer ; refus définitif ⇒ ouvrir les réglages) ⇒ position (précision moyenne, délai 10 s ; repli dernière position connue avec avertissement ; sinon erreur + réessayer).
2. Réinitialisation automatique au retour au premier plan si l'état était une erreur de permission, de service ou d'indisponibilité.
3. Calcul : §5.2. Aligné si `qiblaRelativeAngle < 5° ∨ > 355°` ; une vibration `mediumImpact` à l'entrée dans l'alignement ; halo vert pulsé (1800 ms).
4. Affichage : cap Qibla à 1 décimale, cadran pivoté de `−heading`, diamètre = `min(45 % de la hauteur disponible, largeur − 2 × marge d'écran)` borné [180, 320] (`qiblaDialSize`).

### M7 — Calendrier
1. Grille mensuelle (lundi en premier), navigation ± 500 mois, aujourd'hui surligné. Sous chaque jour, son jour hégirien (§5.15) ; le 1ᵉʳ d'un mois hégirien porte le nom abrégé du mois ; l'en-tête donne les mois hégiriens couverts (ADR 0006).
2. Seuls les jours présents dans le calendrier mensuel chargé sont cliquables ⇒ bottom sheet : date formatée, date hégirienne Diyanet, 6 horaires.

### M8 — Hub « Découvrir »
1. Deux entrées : Calendrier (icône orange) et Hadiths (icône vert clair).
2. Carte « Hadith du jour » (§5.9) ; tap ⇒ ouvre les hadiths sur Bukhari filtré par ce numéro.

### M9 — Coran : lecture
1. Liste des 114 sourates (cache d'abord ; rafraîchissement silencieux si âge ≥ 30 jours ; validation stricte §5.10).
2. Onglet Cüz : grille de 30 cüz ; tap ⇒ sourate de début du cüz.
3. Recherche : active à ≥ 2 caractères ; filtrage local des noms de sourates ; requête API `/search` débouncée 350 ms (20 résultats) ; repli hors ligne sur les sourates en cache ; une saisie `S:V` affiche une carte « aller au verset » (numéro borné).
4. Écran sourate : Bismillah en en-tête sauf sourate 9 et sourate 1 (dont le verset 1 *est* la Bismillah — pas de doublon) ; arabe (ScheherazadeNew) + traduction de la langue de l'app ; taille arabe 16–40 (pas 2, défaut 24) persistée ; taille traduction `round(fontSize × 15/24)` bornée [10, 22].
5. Dernière lecture : sauvegardée à l'ouverture, au scroll (debounce 400 ms) et à la fermeture ; carte « Reprendre » sur l'écran Coran.
6. Appui long sur un verset : favori, copier l'arabe, copier la traduction.
7. Favoris : liste, ouverture au verset, suppression.
8. Verset du jour : §5.11 ; affiché sur l'accueil ; tap ⇒ sourate au verset.
9. Cache des sourates : LRU de 18 sourates (§5.12).

### M10 — Coran : audio
1. **Mode verset** : récitateur verset (défaut id 7) ; enchaînement verset par verset ; fin de sourate ⇒ sourate suivante (arrêt après 114) ; URL manquante ⇒ verset suivant ; erreur de lecture ⇒ arrêt ; l'écran sourate suit l'audio (défilement ou remplacement de l'écran).
2. **Mode sourate complète** : récitateur sourate ; lecture du fichier local s'il existe, sinon streaming ; enchaînement automatique en sautant les pistes indisponibles ; marque-page sauvegardé toutes les 3 s et à pause/seek/stop.
3. Les deux modes sont **mutuellement exclusifs** : démarrer l'un arrête l'autre.
4. Lecture en arrière-plan via `audio_service` (canal `com.ismaeldev.muslim.quran_audio`) avec contrôles précédent / lecture-pause / stop / suivant et seek, sur la notification et l'écran verrouillé.

### M11 — Coran : téléchargements hors ligne
1. Écran de téléchargements : filtres tout / téléchargé / non téléchargé ; sélection des éléments visibles ; dialogue de confirmation avec taille estimée ; suppression unitaire et totale (confirmée).
2. Réglage Wi-Fi uniquement (défaut ✅) pour les lots.
3. Android : file native WorkManager (`quran_complete_surah_downloads`, contrainte UNMETERED si Wi-Fi uniquement, `requiresStorageNotLow`), reprise HTTP `Range`, notification de progression avec pause / reprise / annulation.
4. Vérification d'espace : §5.13. Résultats : `started`, `noWifi`, `insufficientStorage`, `empty`.
5. Chemin : `{applicationSupportDir}/quran_audio/{reciterId}/{NNN}.mp3` (NNN = id de sourate sur 3 chiffres) ; validation INV-11.

### M12 — Hadiths
1. 8 recueils ; édition choisie par `editionFor(langue, recueil)` ; `null` ⇒ édition anglaise + badge « repli ».
2. Téléchargement de l'édition complète (`.min.json` puis repli `.json` sur 404/5xx) ; mise en cache permanente ; pull-to-refresh pour recharger. Pendant le premier téléchargement, l'écran affiche le pourcentage reçu, ou une progression indéterminée si la taille est inconnue (ADR 0008).
3. Navigation par sections ; recherche en mémoire (sous-chaîne insensible à la casse, ou numéro exact si la saisie est numérique).
4. Détail : `PageView` précédent/suivant, grade, section, taille de police 12–22 (défaut 14), favori, copier, **partager** (`"{nomRecueil} #{n} ({grade})\n\n{texte}"`).
5. Progression : dernier numéro par recueil ; bandeau « Reprendre ».
6. Favoris : clé `"{edition}#{number}"`, triés par numéro ; filtre « favoris uniquement ».

### M13 — Vérification de mise à jour
1. Au montage de l'accueil : `GET https://api.github.com/repos/Ismael-sang98/Muslim-App/releases/latest` (timeout 8 s).
2. Comparaison de version §5.7. Si plus récent : dialogue proposant « Plus tard » / « Mettre à jour » ; « Mettre à jour » ouvre l'URL du premier asset `.apk`, sinon la page de la release.
3. Tout échec est silencieux.

### M14 — Proxy Diyanet (`/Users/pc/api-diyanet-horaires`, Node ≥ 20, Express 5, Vercel)
1. `GET /api/horaires/mensuel?ville={id}` (v1, **consommé par l'app**) : scrape `https://namazvakitleri.diyanet.gov.tr/tr-TR/{id}`, retourne toutes les lignes de tableau à 8 cellules (sans validation des heures).
2. `GET /api/v2/horaires/mensuel?ville={id}` (v2) : ne retient qu'un tableau de 28 à 31 jours aux heures valides et aux dates uniques.
3. Validation `ville` : `^\d{1,10}$`. Cache mémoire 24 h (max 1000 entrées, éviction du plus ancien), déduplication des requêtes en vol, 2 tentatives avec backoff 1 s, `Cache-Control: public, s-maxage=86400, stale-while-revalidate=43200` en succès, `no-store` en erreur.
4. Rate-limit 30 req/min/IP ; `helmet` ; CORS ouvert.
5. Codes : 400 (paramètre manquant/invalide), 503 (structure DOM Diyanet changée), 502 (amont indisponible), 504 (timeout amont), 404 (route inconnue).

---

## 5. Formules exactes & exemples numériques

### 5.1 Identifiant de notification
```
id = (year mod 100) × 100000 + month × 10000 + day × 100 + prayerIndex × 10 + kind
kind = 0 (rappel) | 1 (à l'heure)        prayerIndex ∈ [0,5] (ordre PrayerKey)
```
- 2026-12-11, `ogle` (index 2), rappel : 26×100000 + 12×10000 + 11×100 + 2×10 + 0 = **2 721 120** ; à l'heure : **2 721 121**.
- Persistante : **999 999** (réservé).
- ⚠️ Collision connue : 2026-12-dd et 2027-02-dd produisent tous deux la base 2 720 000. Inatteignable dans une fenêtre de 31 jours (accepté).

### 5.2 Cap Qibla (azimut orthodromique initial)
```
φ1 = lat·π/180, λ1 = lon·π/180, φK = 21.4225·π/180, λK = 39.8262·π/180, Δλ = λK − λ1
x = sin Δλ · cos φK
y = cos φ1 · sin φK − sin φ1 · cos φK · cos Δλ
qiblaBearing = (atan2(x, y) · 180/π + 360) mod 360
qiblaRelativeAngle = (qiblaBearing − heading + 360) mod 360
isAligned = qiblaRelativeAngle < 5 ∨ qiblaRelativeAngle > 355
```
- İstanbul (41.0082, 28.9784) ⇒ **≈ 151,6°** (± 0,2). New York (40.7128, −74.0060) ⇒ **≈ 58,5°**.
- Cap 151,6° (İstanbul), heading 149° ⇒ relatif 2,6° ⇒ aligné. Heading 140° ⇒ 11,6° ⇒ non aligné. Les bornes 5° et 355° sont exclues.

### 5.3 Validité d'un calendrier mensuel (`isPrayerScheduleValidForMonth`)
```
monthKey = "YYYY-MM", 1 ≤ MM ≤ 12
firstRequiredDay = (monthKey == mois courant de referenceDate) ? referenceDate.day : 1
lastDay = nombre de jours du mois
valide ⇔ ∀ entrée du mois : date ~ ^\d{4}-\d{2}-\d{2}$ ∧ ∀ PrayerKey : heure ~ ^\d{2}:\d{2}$, h ≤ 23, m ≤ 59, (h,m) ≠ (00,00)
        ∧ ∀ d ∈ [firstRequiredDay, lastDay] : une entrée "monthKey-dd" existe
```
- Construction (`prayerScheduleForMonth`) : entrées du mois + `"{mois suivant}-01"`, dédupliquées par date (la dernière l'emporte), triées par date.
- Exemple : référence 2026-12-11, réponse avec 11→31 décembre complets ⇒ **valide**. Réponse 11→30 décembre ⇒ **invalide** (31 manquant). Même réponse pour `2027-01` contenant seulement le 01 ⇒ janvier **ignoré** (mois partiel, non persisté).
- Les dates API `"13 Haziran 2026 Cumartesi"` sont normalisées en `"2026-06-13"` ; un mois inconnu devient `"01"` ; un format illisible est conservé brut (donc rejeté par la validation).

### 5.4 Fraîcheur du cache
```
age = now − cachedAt
fresh ⇔ age < 24 h ; stale ⇔ age ≥ 48 h ; aging sinon
```
- `cachedAt` = 2026-12-10 08:00, now = 2026-12-11 14:00 ⇒ age 30 h ⇒ **aging** ⇒ rechargement réseau en arrière-plan, cache affiché.

### 5.5 Date hégirienne tabulaire (repli)
```
a = ⌊(14 − m)/12⌋ ; y' = y + 4800 − a ; m' = m + 12a − 3
JD = d + ⌊(153m' + 2)/5⌋ + 365y' + ⌊y'/4⌋ − ⌊y'/100⌋ + ⌊y'/400⌋ − 32045
l = JD − 1948440 + 10632 ; n = ⌊(l−1)/10631⌋ ; l = l − 10631n + 354
j = ⌊(10985−l)/5316⌋·⌊50l/17719⌋ + ⌊l/5670⌋·⌊43l/15238⌋
l = l − ⌊(30−j)/15⌋·⌊17719j/50⌋ − ⌊j/16⌋·⌊15238j/43⌋ + 29
mois = ⌊24l/709⌋ ; jour = l − ⌊709·mois/24⌋ ; année = 30n + j − 30
```
- 2024-03-11 ⇒ **1 Ramazan 1445** ; 2026-07-11 ⇒ **25 Muharrem 1448** ; 2000-01-01 ⇒ **24 Ramazan 1420**. Précision ± 1 jour.

### 5.6 Prochaine prière, compte à rebours, durée persistante
```
nextPrayer = min{ k ∈ PrayerKey | time(today,k) > now } sinon time(tomorrow, imsak) sinon null
currentPrayer = max{ k | time(today,k) ≤ now } sinon null
countdown = nextPrayer − now → "HH : MM : SS" (heures non bornées)
persistentDurationMinutes = min(⌈(next − now) / 60 s⌉, 1440)
```
- now 11:58:30, `ogle` 13:05 ⇒ countdown **01 : 06 : 30** ; durée persistante ⌈66,5⌉ = **67 min**.
- now 22:30 après `yatsi` 19:42, `imsak` du lendemain 06:43 ⇒ next = imsak J+1, countdown **08 : 13 : 00**.
- Rappel `ogle` 13:05 avec 10 min ⇒ **12:55** ; avec 30 min ⇒ **12:35**.

### 5.7 Comparaison de version (mise à jour)
```
tag = tag_name sans "v" initial ; parts = split(".") ; p_i = int.tryParse(part_i) ?? 0 (i ∈ 0..2)
isNewer ⇔ comparaison lexicographique (major, minor, patch) strictement supérieure ; le suffixe "+build" de la version locale est ignoré
```
- `v2.8.0` vs `2.7.2` ⇒ **true**. `v2.7.2` vs `2.7.2` ⇒ false. `v2.7.3-beta` ⇒ patch `"3-beta"` → 0 ⇒ 2.7.0 ⇒ **false** (limite connue).

### 5.8 Détection GPS de district
```
normalize(s) = lower(foldTurkish(s)) sans "(…)" puis sans [^a-z0-9]
province = match exact normalize(administrativeArea) == normalize(province_nom)
           sinon containment (dans un sens ou l'autre) si |normalisé| ≥ 4
district  = pour candidat ∈ [subAdministrativeArea, locality, subLocality] : exact, puis containment si ≥ 4
           sinon district de la province dont le nom contient "merkez"
```
- `administrativeArea="İstanbul"` → `istanbul` = `ISTANBUL` → `istanbul` ⇒ province trouvée ; `subAdministrativeArea="Üsküdar"` → `uskudar` ⇒ district `ÜSKÜDAR`.
- Position : précision moyenne, délai 15 s (onboarding/réglages).

### 5.9 Hadith du jour
```
items = hadiths Bukhari (édition langue, repli eng) au texte non vide
dayOfYear = (date − 1ᵉʳ janvier de l'année).inDays   // base 0
dailyHadith = items[dayOfYear mod |items|]
```
- 2026-12-11 ⇒ dayOfYear = **344** ⇒ `items[344 mod N]`.

### 5.10 Validité du cache Coran
- Chapitres : exactement 114 ids uniques ∈ [1,114], `name_arabic` et `name_simple` non vides, `verses_count ≥ 3`.
- Versets d'une sourate `s` à `n` versets : clés `"s:1" … "s:n"` dans l'ordre, `text_uthmani` non vide, ≥ 3 traductions non vides par verset, total = `verses_count`.
- Verset du jour : clé `^\d{1,3}:\d{1,3}$`, arabe non vide, ≥ 1 traduction.

### 5.11 Verset du jour
```
si cache.daily_verse.date == aujourd'hui (local, YYYY-MM-DD) ⇒ cache
sinon GET /verses/random ; succès ⇒ persister {date, verse} ; échec ⇒ ancien verset en cache
```

### 5.12 LRU des sourates
```
limite = 18 ; lecture ou écriture d'une sourate ⇒ placée en fin (plus récente)
si |cache| > 18 ⇒ évincer la tête ; toutes les 6 évictions ⇒ compactage de la box
```
- Écrire 1..19 ⇒ sourate 1 évincée. Puis lire 2, écrire 20 ⇒ sourate 3 évincée.

### 5.13 Espace requis pour un lot de téléchargement
```
requis = Σ file_size(pistes sélectionnées) + 50 MiB ; insufficientStorage ⇔ usableSpace < requis
```
- 3 sourates de 40 MiB ⇒ 120 + 50 = **170 MiB** requis.

### 5.14 Police de traduction du Coran
```
translationFontSize = clamp(arabicFontSize × 15 / 24, 10, 22)
```
- 24 ⇒ **15** ; 16 ⇒ **10** ; 40 ⇒ 25 → **22**.

---

### 5.15 Date hégirienne d'un jour du calendrier (ADR 0006)
```
diyanet(d)   = dateHijri du jour chargé d, lue « J Mois AAAA » (mois comparé sans lettres turques ni casse), sinon ∅
anchor       = jour chargé A avec diyanet(A) ≠ ∅ le plus proche de d, si |d − A| ≤ 45 jours
k            = l'unique k ∈ [−2, 2] tel que tabulaire(A + k) = diyanet(A) (0 sans anchor ou sans solution)
hégirien(d)  = diyanet(d) si ≠ ∅, sinon tabulaire(d + k)        (tabulaire : §5.5)
```
- Diyanet donne « 2 Recep 1448 » pour le 2026-12-11, le calcul tabulaire « 1 Recep 1448 » ⇒ k = 1. Le 2026-12-10, non chargé, vaut tabulaire(2026-12-11) = **1 Recep 1448** ; le 2026-11-20 vaut tabulaire(2026-11-21) = **10 Cemaziyelahir 1448**. La suite reste continue avec les jours Diyanet : ni doublon ni jour sauté.
- Aucun jour chargé à moins de 45 jours ⇒ calcul seul (± 1 jour).

## 6. Registre des défauts connus (entrée de la roadmap de refactoring)

| ID | Module | Défaut | Gravité |
| :--- | :--- | :--- | :---: |
| DEF-01 | M4 | `OnboardingState.copyWith` ne peut pas remettre le district à `null` : changer de province conserve l'ancien district et « Continuer » reste actif. | Haute |
| DEF-02 | M2 | La planification ne couvre que le mois chargé (+ 1ᵉʳ jour suivant) : en fin de mois, très peu de notifications sont programmées tant que l'app n'est pas rouverte. | Haute |
| DEF-03 | M2 | Appels concurrents de `scheduleMonthlyPrayers` (resume + chargement) ⇒ course sur `cancelAll`. | Moyenne |
| DEF-04 | M10 | `AudioNotifier` s'approprie les contrôles de la notification média dès sa création et les annule à son `dispose`, même quand le mode sourate complète joue. | Haute |
| DEF-05 | M12 | Ouvrir un favori hadith transmet l'édition du favori tapé à toutes les pages du `PageView` (recueils mélangés) ⇒ mauvaise clé de favori. | Moyenne |
| DEF-06 | M9 | Les favoris Coran stockent et affichent toujours la traduction **turque** (`trText`). | Moyenne |
| DEF-07 | M9 | Un tap sur un cüz ouvre la sourate au verset 1 au lieu du verset de début du cüz (ex. cüz 2 ⇒ 2:142). | Basse |
| DEF-08 | Transverse | Chaînes codées en dur en turc (INV-06) : nom du canal `prayer_channel`, noms de prières dans les bascules de notification, dialogue de mise à jour, pied de page « À propos », libellé `'Ayet'` de la carte Reprendre, mois hégiriens du repli, libellé natif par défaut « Sonraki Namaz ». | Moyenne |
| DEF-09 | M1 | Le proxy renvoie 504 en cas de timeout amont, mappé en `ServerException` au lieu de `ApiTimeoutException`. | Basse |
| DEF-10 | Shell | `AnimatedSwitcher` + `ValueKey(index)` autour de l'`IndexedStack` détruit l'état des onglets à chaque changement. | Moyenne |
| DEF-11 | M7 | Le calendrier ne montre que le mois chargé ; les jours passés du mois courant et les autres mois sont vides. | Basse |
| DEF-12 | M6 | Pas de correction de déclinaison magnétique, pas d'invite de calibration, pas de lissage du cap. | Basse |
| DEF-13 | M1 | Nommage inversé de la fraîcheur (`offline` pour 24–48 h) ; `DataFreshness` et `hasCache` non exploités par l'UI. | Basse |
| DEF-14 | M11 | Un téléchargement unitaire Dart peut supprimer le `.part` en cours d'écriture par le worker natif ; le téléchargement unitaire ignore « Wi-Fi uniquement » ; Ethernet = Wi-Fi côté Dart mais pas côté natif (UNMETERED). | Moyenne |
| DEF-15 | M11 | Le polling d'état natif (700 ms) tourne en permanence, même à l'arrêt. | Basse |
| DEF-16 | M12 | La box `hadith_cache` (non lazy) charge toutes les éditions en RAM au démarrage (plusieurs Mo chacune). | Moyenne |
| DEF-17 | M9 | Une seule traduction manquante sur un verset invalide toute la sourate. | Basse |
| DEF-18 | Démarrage | Aucun gestionnaire d'erreurs global (`FlutterError.onError`, `PlatformDispatcher.onError`). | Moyenne |
| DEF-19 | Qualité | 9 fichiers > 700 lignes (`surah_screen` 1326, `hadith_screen` 1182, `quran_audio_screen` 1165, `full_surah_audio_provider` 1128, `settings_screen` 934, `quran_screen` 928, `qibla_screen` 902, `quran_downloads_screen` 886, `home_screen` 748, `quran_provider` 723) ; logique métier dans les écrans. | Haute |
| DEF-20 | Qualité | Code mort : `progress_bar_widget`, `countdown_timer_widget`, `city_selector_widget`, `language_selector_widget`, `selectedMonthProvider`, `selectedDayProvider`, `fetchSurahAudioUrl`, `collectionAvailableForAnyLang`, `onRefresh` de l'en-tête, `navigationBarTheme`, alias legacy d'`AppTheme`, bloc commenté de capsule de localisation, `test/widget_test.dart` placeholder. | Basse |
| DEF-21 | Config | Namespace Gradle `com.example.namaz_vakti` ≠ `applicationId` `com.ismaeldev.muslim` ; titre `MaterialApp` « Namaz Vakti » ≠ libellé « Muslim ». | Basse |
| DEF-22 | Sécurité | La clé API Quran est compilée en clair dans l'APK ; aucun fichier modèle `quran_config.example.dart` ⇒ un clone neuf ne compile pas. | Moyenne |
| DEF-23 | Thème | `BlobBackground` impose un fond vert foncé fixe : le mode clair n'a quasiment aucun effet visible. | Basse |
| DEF-24 | Widgets | `HomeWidget.updateWidget(androidName:)` cherche la classe sous l'`applicationId` (`com.ismaeldev.muslim.*`) alors que les providers vivent dans `com.example.namaz_vakti` : le rafraîchissement demandé par Flutter échoue (`ClassNotFoundException`), les widgets n'attendent que leur mise à jour native. Constaté en recette 2.8.0 (2026-12-13), présent depuis la 2.7.2. | Moyenne |

---

## 7. Indicateurs de succès

| KPI | Cible |
| :--- | :--- |
| Écart horaire vs site Diyanet | 0 minute (identité stricte) |
| Notifications délivrées à ± 1 min (alarme exacte autorisée) | ≥ 99 % |
| Démarrage à froid → horaires visibles (cache présent) | < 1,5 s |
| Fichiers Dart > 300 lignes (hors code généré) après refactoring | 0 |
| `dart analyze lib/ test/` | 0 problème |
| Couverture des formules §5 par des tests unitaires | 100 % |
