# 09 — Rôles, permissions & isolation

> L'application n'a **ni comptes, ni serveur applicatif, ni multi-tenant**. Le « contrôle d'accès » porte donc sur trois axes : (1) le rôle unique côté app, (2) les **permissions système Android** (le vrai garde-fou), (3) les acteurs externes (proxy, services tiers) et ce qu'ils peuvent voir.

---

## 1. Hiérarchie des rôles & états d'authentification

| Rôle / acteur | Description | Authentification |
| :--- | :--- | :--- |
| `device_user` | Toute personne utilisant l'appareil. Unique rôle applicatif. | Aucune (verrou de l'appareil uniquement). |
| `system_scheduler` | AlarmManager / WorkManager / BootReceiver agissant sans UI. | Permissions manifeste. |
| `widget_host` | Lanceur Android affichant les widgets. | Lecture des SharedPreferences `home_widget` via les `AppWidgetProvider` de l'app. |
| `maintainer` | Développeur publiant les APK et opérant le proxy. | GitHub + Vercel (hors app). |
| `anonymous_internet_client` | Tout client appelant le proxy public. | Aucune ; rate-limit 30 req/min/IP. |

États applicatifs (pas d'authentification, mais des **gates**) :
| État | Condition | Accès |
| :--- | :--- | :--- |
| `onboarding` | `settings.villeId == ''` | `OnboardingScreen` uniquement. |
| `ready` | `settings.villeId != ''` | `MainShell` et tous les écrans. |

---

## 2. Matrice CRUD — ressources locales × acteurs

| Ressource | `device_user` | `system_scheduler` (natif) | `widget_host` | Services externes |
| :--- | :--- | :--- | :--- | :--- |
| `AppSettings` (box `settings`) | ✅ Lire · ✅ Modifier (Réglages, onboarding) · ❌ Supprimer (hors désinstallation) | ❌ | ❌ | ❌ |
| Calendriers de prières (`prayer_cache`) | ✅ Lire · ✅ Rafraîchir (pull-to-refresh) · ❌ Éditer | ❌ (lit la copie `home_widget`) | ✅ Lire la copie `prayer_schedule_json` | Proxy : ✅ fournit (écriture via l'app après validation) |
| Notifications planifiées | ✅ Activer/désactiver par prière · ✅ délai | ✅ Déclencher, restaurer au boot | ❌ | ❌ |
| Notification persistante | ❌ (pas de réglage ; DEF hors roadmap) · ✅ Masquer via réglages système Android | ✅ Mettre à jour à chaque prière | ❌ | ❌ |
| Widgets | ✅ Ajouter/retirer (lanceur) | ✅ Rafraîchir (alarme) | ✅ Lire | ❌ |
| Contenu Coran en cache | ✅ Lire · ✅ Rafraîchir implicite | ❌ | ❌ | quran.com : ✅ fournit |
| Favoris / dernière lecture Coran | ✅ CRUD complet | ❌ | ❌ | ❌ |
| Fichiers audio téléchargés | ✅ Créer (télécharger) · ✅ Lire · ✅ Supprimer (unitaire / tout) | ✅ Créer (WorkManager) · ✅ Pause/Reprise/Annulation via actions de notification | ❌ | CDN audio : ✅ fournit |
| Éditions hadith en cache | ✅ Lire · ✅ Rafraîchir | ❌ | ❌ | jsDelivr : ✅ fournit |
| Favoris / progression hadith | ✅ CRUD complet | ❌ | ❌ | ❌ |
| Position GPS | ✅ Fournir (avec permission) — utilisée en mémoire seulement | ❌ | ❌ | Géocodeur Android : ✅ reçoit les coordonnées (service système) ; ❌ tout autre tiers |

---

## 3. Permissions système Android (manifeste)

| Permission | Demandée à l'exécution ? | Quand | Fonction | Refus ⇒ |
| :--- | :---: | :--- | :--- | :--- |
| `INTERNET` | Non | — | Toutes les API | — |
| `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | Oui | Tap « Utiliser ma position » / ouverture Qibla | Détection district, Qibla | `LOCATION_PERMISSION_DENIED(_FOREVER)` ; sélection manuelle toujours possible |
| `POST_NOTIFICATIONS` (API 33+) | Oui | Fin d'onboarding | Notifications | `NOTIFICATION_PERMISSION_DENIED` |
| `SCHEDULE_EXACT_ALARM` | Oui (écran système) | Tap sur le bandeau accueil | Précision ± 0 min | `EXACT_ALARM_DENIED` (mode inexact) |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | Oui (dialogue système) | Fin d'onboarding | Fiabilité Doze | Notifications potentiellement retardées |
| `RECEIVE_BOOT_COMPLETED` | Non | — | Restauration alarmes/persistante/widgets | — |
| `VIBRATE`, `WAKE_LOCK` | Non | — | Notifications, audio | — |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Non | — | Lecture audio arrière-plan | — |
| `FOREGROUND_SERVICE_DATA_SYNC` | Non | — | Téléchargements WorkManager | — |

**Règle** : aucune nouvelle permission sans mise à jour de ce tableau + `PROD_CONFIG.md`. Les permissions `USE_EXACT_ALARM`, `ACCESS_BACKGROUND_LOCATION`, `READ/WRITE_EXTERNAL_STORAGE` sont **interdites**.

---

## 4. Visibilité des données & isolation

| Règle | Détail |
| :--- | :--- |
| ISO-01 — Données locales privées | Toutes les box Hive et fichiers audio sont dans le stockage interne de l'app (non accessible aux autres apps sans root). `allowBackup=false`. |
| ISO-02 — Composants exportés | Exactement **3** composants sont `exported="true"` (état vérifié du manifeste) : `MainActivity` (launcher), `AudioService` et `MediaButtonReceiver` (contrôles média). Tous les autres — `AppWidgetProvider`s, receivers de notifications locales, receivers boot/heure, `REFRESH_PERSISTENT_PRAYER`, `UPDATE_PRAYER_WIDGETS`, actions de téléchargement, `SystemForegroundService` — sont `exported="false"` (les broadcasts système et `PendingIntent` de l'app les atteignent quand même). Ajouter un composant exporté exige une justification dans ce tableau. |
| ISO-03 — PendingIntent | Tous créés avec `FLAG_IMMUTABLE` (API 31+). |
| ISO-04 — Minimisation des requêtes sortantes | Seul `districtId` (non personnel, partagé par des milliers d'utilisateurs) quitte l'appareil pour les horaires. Aucun identifiant d'appareil, aucun cookie, aucun header personnalisé. |
| ISO-05 — Saisie de recherche | La requête de recherche Coran est envoyée à quran.com ; aucune autre saisie utilisateur ne quitte l'appareil. |
| ISO-06 — Partage | Le partage (hadith) passe par la feuille système `share_plus` ; l'app ne choisit jamais le destinataire. |
| ISO-07 — Proxy | Ne journalise que `ville_id`, code d'erreur et statut distant ; l'IP n'est ni loggée ni stockée par l'application (Vercel conserve ses propres journaux d'accès). |
| ISO-08 — IDOR | Non applicable (pas de ressource serveur par utilisateur). Le seul paramètre client du proxy est validé `^\d{1,10}$`. |
