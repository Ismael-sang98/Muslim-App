// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Horaires de Prière';

  @override
  String get nextPrayer => 'Prochaine Prière';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get settings => 'Paramètres';

  @override
  String get city => 'Ville';

  @override
  String get language => 'Langue';

  @override
  String get notifications => 'Notifications';

  @override
  String get reminderBefore => 'minutes avant rappel';

  @override
  String get imsak => 'Imsak (Fajr)';

  @override
  String get gunes => 'Lever du soleil';

  @override
  String get ogle => 'Dhuhr';

  @override
  String get ikindi => 'Asr';

  @override
  String get aksam => 'Maghrib';

  @override
  String get yatsi => 'Isha';

  @override
  String get offlineMode => 'Mode Hors-ligne';

  @override
  String get refreshData => 'Rafraîchir les données';

  @override
  String get selectCity => 'Sélectionner une ville';

  @override
  String get selectProvince => 'Sélectionner une province';

  @override
  String get selectDistrict => 'Sélectionner un district';

  @override
  String selectDistrictIn(String province) {
    return 'Sélectionner un district — $province';
  }

  @override
  String get darkMode => 'Mode Sombre';

  @override
  String get lightMode => 'Mode Clair';

  @override
  String get systemMode => 'Mode Système';

  @override
  String prayerTime(String prayer) {
    return 'Heure de $prayer';
  }

  @override
  String minutes(int count) {
    return '$count minutes';
  }

  @override
  String get dataStale => 'Les données peuvent être périmées';

  @override
  String get noConnection => 'Pas de connexion internet';

  @override
  String get retry => 'Réessayer';

  @override
  String get welcome => 'Bienvenue';

  @override
  String get chooseLanguage => 'Choisissez votre langue';

  @override
  String get chooseCity => 'Choisissez votre ville';

  @override
  String get startApp => 'Commencer';

  @override
  String get calendar => 'Calendrier';

  @override
  String get hijriDate => 'Date Hégirienne';

  @override
  String get province => 'Province';

  @override
  String get district => 'District';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String get errorLoadingData => 'Erreur lors du chargement des données';

  @override
  String get appVersion => 'Version de l\'application';

  @override
  String get home => 'Accueil';

  @override
  String get reminderDelay => 'Délai de rappel';

  @override
  String get notificationSound => 'Son de notification';

  @override
  String get theme => 'Thème';

  @override
  String get about => 'À propos';

  @override
  String get noDataOffline =>
      'Les horaires sont temporairement indisponibles. La mise à jour automatique continue.';

  @override
  String get dataUpdated => 'Données mises à jour';

  @override
  String prayerReminder(String prayer, int minutes) {
    return 'Prière $prayer dans $minutes minutes';
  }

  @override
  String get currentPrayer => 'Prière en cours';

  @override
  String get timeRemaining => 'Temps restant';

  @override
  String get hijri => 'Hégire';

  @override
  String get gregorian => 'Grégorien';

  @override
  String get searchCity => 'Rechercher une ville...';

  @override
  String get searchDistrict => 'Rechercher un district...';

  @override
  String get notificationEnabled => 'Notification activée';

  @override
  String get notificationDisabled => 'Notification désactivée';

  @override
  String get serverError => 'Erreur serveur. Veuillez réessayer.';

  @override
  String get updateRequired => 'Mise à jour de l\'application requise';

  @override
  String get permissionDenied => 'Permission de notification refusée';

  @override
  String get enableNotifications => 'Activer les notifications';

  @override
  String get minutesBefore5 => '5 minutes avant';

  @override
  String get minutesBefore10 => '10 minutes avant';

  @override
  String get minutesBefore15 => '15 minutes avant';

  @override
  String get minutesBefore30 => '30 minutes avant';

  @override
  String get sectionAppearance => 'APPARENCE';

  @override
  String get sectionLanguage => 'LANGUE';

  @override
  String get sectionLocation => 'EMPLACEMENT';

  @override
  String get sectionReminder => 'RAPPEL';

  @override
  String get sectionNotifications => 'NOTIFICATIONS';

  @override
  String get sectionAbout => 'À PROPOS';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeSystem => 'Système';

  @override
  String get notSelected => 'Non sélectionné';

  @override
  String get aboutApp => 'À propos de l\'application';

  @override
  String reminderDescription(int count) {
    return 'Recevez une notification $count minutes avant chaque prière';
  }

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String get langTurkish => 'Türkçe';

  @override
  String get langEnglish => 'English';

  @override
  String get langFrench => 'Français';

  @override
  String get searchHint => 'Rechercher...';

  @override
  String get continueButton => 'Continuer';

  @override
  String get badgeStale => 'Ancien';

  @override
  String get badgeOffline => 'Hors ligne';

  @override
  String get exactAlarmsDisabled =>
      'Notifications exactes désactivées — Appuyez pour activer';

  @override
  String get qiblaDirection => 'Direction de la Qibla';

  @override
  String get qiblaSubtitle => 'Trouvez la direction de la Kaaba';

  @override
  String get verseOfTheDay => 'Verset du jour';

  @override
  String get cityNotSelected => 'Aucune ville sélectionnée';

  @override
  String get explore => 'Découvrir';

  @override
  String get calendarSubtitle => 'Horaires de prière mensuels';

  @override
  String get hadith => 'Hadith';

  @override
  String get hadithSubtitle => 'Lire les recueils authentiques';

  @override
  String get hadithOfTheDay => 'HADITH DU JOUR';

  @override
  String get readMore => 'Lire la suite';

  @override
  String get qibla => 'Qibla';

  @override
  String get locationPermissionNeeded =>
      'L\'autorisation de localisation est requise.\nAccordez l\'accès pour calculer la direction de la Qibla.';

  @override
  String get grantPermission => 'Autoriser';

  @override
  String get openSettings => 'Ouvrir les réglages';

  @override
  String get qiblaLocationUnavailable =>
      'Impossible d\'obtenir une position fiable. Réessayez dans un endroit dégagé.';

  @override
  String get qiblaLastKnownLocationWarning =>
      'Dernière position connue utilisée. La direction peut être approximative.';

  @override
  String get noMagnetometer =>
      'Aucun capteur magnétomètre trouvé sur cet appareil.';

  @override
  String get kaabaMecca => 'Kaaba • La Mecque';

  @override
  String get kaabaDirection => 'DIRECTION DE LA KAABA';

  @override
  String get facingQibla => 'Vous êtes face à la Qibla';

  @override
  String get rotatePhone => 'Tournez votre téléphone';

  @override
  String get quran => 'Coran';

  @override
  String get quranSearchHint => 'Rechercher ou taper 2:255';

  @override
  String get surahs => 'Sourates';

  @override
  String get verses => 'Versets';

  @override
  String get juz => 'Juz';

  @override
  String get continueReading => 'Reprendre la lecture';

  @override
  String get connectionError => 'Erreur de connexion.';

  @override
  String get connectionErrorCheckInternet =>
      'Erreur de connexion.\nVeuillez vérifier votre connexion internet.';

  @override
  String get connectionErrorRetry => 'Erreur de connexion. Veuillez réessayer.';

  @override
  String get noVerseResults => 'Aucun verset trouvé.';

  @override
  String get goDirectly => 'Aller directement';

  @override
  String get copyArabic => 'Copier le texte arabe';

  @override
  String get copyTranslation => 'Copier la traduction';

  @override
  String get copied => 'Copié !';

  @override
  String get removeFromFavorites => 'Retirer des favoris';

  @override
  String get addToFavorites => 'Ajouter aux favoris';

  @override
  String get loadingError => 'Erreur de chargement';

  @override
  String get favorites => 'Favoris';

  @override
  String get noFavoritesYet => 'Vous n\'avez pas encore ajouté de favoris.';

  @override
  String get favoritesHint =>
      'Appuyez longuement sur un verset pour l\'ajouter aux favoris.';

  @override
  String get reciter => 'Récitateur';

  @override
  String get hadithSearchHint => 'Rechercher (texte ou n°)...';

  @override
  String get chapters => 'Chapitres';

  @override
  String get hadithsLabel => 'hadiths';

  @override
  String get collectionUnavailableInLang =>
      'Ce recueil n\'est pas disponible dans la langue choisie — affiché en anglais';

  @override
  String get noResults => 'Aucun résultat';

  @override
  String get noFavoriteHadith => 'Aucun hadith favori';

  @override
  String get favoriteHadithHint =>
      'Appuyez sur ⭐ pour ajouter un hadith à vos favoris';

  @override
  String get errorTimeout => 'La requête a expiré. Veuillez réessayer.';

  @override
  String get errorNoInternet =>
      'Pas de connexion internet. Vous êtes hors ligne.';

  @override
  String errorServer(int code) {
    return 'Erreur serveur ($code).';
  }

  @override
  String get fontSize => 'Taille du texte';

  @override
  String resumeReadingAt(int number) {
    return 'Reprenez où vous vous êtes arrêté · #$number';
  }

  @override
  String get favorite => 'Favori';

  @override
  String get favorited => 'Ajouté';

  @override
  String get copy => 'Copier';

  @override
  String get share => 'Partager';

  @override
  String get previous => 'Précédent';

  @override
  String get next => 'Suivant';

  @override
  String get dataSource => 'Source des données';

  @override
  String get developer => 'Développeur';

  @override
  String get contact => 'Contact';

  @override
  String get useMyLocation => 'Utiliser ma position';

  @override
  String get locating => 'Localisation…';

  @override
  String get locationServiceOff =>
      'Les services de localisation sont désactivés. Veuillez les activer.';

  @override
  String get locationPermissionDenied =>
      'Autorisation de localisation refusée.';

  @override
  String get cityNotDetected =>
      'Impossible de détecter votre ville automatiquement, sélectionnez-la manuellement.';

  @override
  String get locationError => 'Impossible d\'obtenir votre position.';

  @override
  String get locationOpenSettings =>
      'Autorisation de localisation désactivée. Activez-la dans les Réglages.';

  @override
  String cityDetected(String city) {
    return '$city sélectionnée';
  }

  @override
  String get persistentChannelName => 'Prochaine prière';

  @override
  String get persistentChannelDescription =>
      'Affiche l\'heure de la prochaine prière';

  @override
  String get prayerChannelName => 'Notifications de prière';

  @override
  String get prayerChannelDescription =>
      'Rappels et alertes aux heures de prière';

  @override
  String persistentEntryTitle(String prayer, String time) {
    return '$prayer · $time';
  }

  @override
  String persistentBodyWithCity(String remaining, String city) {
    return '$remaining  •  $city';
  }

  @override
  String persistentTimeRemaining(String duration) {
    return 'Dans $duration';
  }

  @override
  String persistentDurationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String persistentDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String notifReminderTitle(String prayer) {
    return '🕌 Prière $prayer';
  }

  @override
  String notifReminderBody(String prayer, int minutes) {
    return '$minutes minutes avant la prière $prayer';
  }

  @override
  String notifAtTimeTitle(String prayer) {
    return '🕌 C\'est l\'heure de $prayer';
  }

  @override
  String notifAtTimeBody(String prayer) {
    return 'C\'est l\'heure de la prière $prayer';
  }

  @override
  String audioVerse(int number) {
    return 'Verset $number';
  }

  @override
  String get openCurrentVerse => 'Ouvrir le verset en cours';

  @override
  String get quranAudio => 'Audio du Coran';

  @override
  String get resumeListening => 'Reprendre l’écoute';

  @override
  String get fullSurahRecitation => 'Lecture complète des sourates';

  @override
  String get audioUnavailable => 'Indisponible pour ce récitateur';

  @override
  String get downloadForOffline => 'Télécharger pour écouter hors ligne';

  @override
  String get cancelDownload => 'Annuler le téléchargement';

  @override
  String downloadProgress(int percent) {
    return 'Téléchargement · $percent %';
  }

  @override
  String get availableOffline => 'Disponible hors ligne';

  @override
  String get deleteDownload => 'Supprimer le fichier téléchargé';

  @override
  String downloadComplete(String surah) {
    return '$surah a été téléchargée';
  }

  @override
  String get downloadFailed =>
      'Échec du téléchargement. Vérifiez votre connexion.';

  @override
  String get downloadDeleted => 'Fichier téléchargé supprimé';

  @override
  String get deleteDownloadedSurahTitle => 'Supprimer la sourate téléchargée ?';

  @override
  String deleteDownloadedSurahMessage(String surah) {
    return 'L’audio téléchargé de $surah sera supprimé de cet appareil.';
  }

  @override
  String get delete => 'Supprimer';

  @override
  String get manageDownloads => 'Gérer les téléchargements';

  @override
  String get quranDownloads => 'Téléchargements du Coran';

  @override
  String get wifiOnlyDownloads => 'Télécharger uniquement en Wi-Fi';

  @override
  String get wifiOnlyDownloadsDescription =>
      'Évite d’utiliser les données mobiles';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get deselectAll => 'Désélectionner';

  @override
  String selectedSurahsCount(int count) {
    return '$count sourates sélectionnées';
  }

  @override
  String get confirmBatchDownloadTitle => 'Commencer le téléchargement ?';

  @override
  String confirmBatchDownloadMessage(int count, String size) {
    return '$count sourates seront téléchargées. Taille estimée : $size.';
  }

  @override
  String get startDownload => 'Commencer';

  @override
  String get wifiRequiredForDownloads =>
      'Une connexion Wi-Fi est nécessaire. Réessayez après vous être connecté.';

  @override
  String get deleteAllDownloads => 'Supprimer tous les téléchargements';

  @override
  String get confirmDeleteAllDownloads =>
      'Toutes les sourates téléchargées pour ce récitateur seront supprimées de cet appareil.';

  @override
  String get allDownloadsDeleted =>
      'Tous les téléchargements ont été supprimés';

  @override
  String downloadedSurahsCount(int count) {
    return '$count sourates hors ligne';
  }

  @override
  String storageUsed(String size) {
    return 'Espace utilisé : $size';
  }

  @override
  String get allSurahs => 'Toutes';

  @override
  String get downloaded => 'Téléchargées';

  @override
  String get notDownloaded => 'Non téléchargées';

  @override
  String get downloadingNow => 'Téléchargement en cours';

  @override
  String estimatedSize(String size) {
    return 'Taille estimée : $size';
  }

  @override
  String get download => 'Télécharger';

  @override
  String get downloadQueue => 'File de téléchargement';

  @override
  String downloadQueueCompleted(int count) {
    return '$count sourates téléchargées';
  }

  @override
  String get waitingForWifi => 'En attente d’une connexion Wi-Fi';

  @override
  String get downloadPausedAfterError => 'Téléchargement en pause — réessayez';

  @override
  String get downloadQueuePaused => 'File de téléchargement en pause';

  @override
  String batchDownloadCount(int completed, int total) {
    return '$completed/$total terminés';
  }

  @override
  String get pauseDownloads => 'Mettre les téléchargements en pause';

  @override
  String get resumeDownloads => 'Reprendre les téléchargements';

  @override
  String get cancelAllDownloads => 'Annuler tous les téléchargements';

  @override
  String get loading => 'Chargement…';

  @override
  String get close => 'Fermer';

  @override
  String get downloadNotificationChannelDescription =>
      'Téléchargements audio du Coran hors ligne en arrière-plan';

  @override
  String get downloadsCompletedNotification =>
      'Les sourates sélectionnées ont été téléchargées';

  @override
  String insufficientStorageForDownloads(String required, String available) {
    return 'Espace insuffisant. Nécessaire : $required, disponible : $available.';
  }

  @override
  String get errorRateLimited =>
      'Trop de requêtes. Nouvel essai dans quelques minutes.';

  @override
  String get errorDiyanetStructure =>
      'La source officielle a changé. Une mise à jour est nécessaire.';

  @override
  String get errorQuranUnavailable =>
      'Le contenu du Coran en ligne est indisponible dans cette version.';

  @override
  String get errorStorage =>
      'Impossible de lire les données de l\'application.';

  @override
  String get downloadAlreadyQueued =>
      'Cette sourate est déjà en cours de téléchargement.';

  @override
  String get queuedForDownload => 'En file d’attente';

  @override
  String get navHome => 'Accueil';

  @override
  String get navQuran => 'Coran';

  @override
  String get navExplore => 'Découvrir';

  @override
  String get navSettings => 'Réglages';

  @override
  String get showAllPrayers => 'Toutes les prières';

  @override
  String get hideAllPrayers => 'Masquer les prières';

  @override
  String prayerTomorrow(String prayer) {
    return '$prayer · Demain';
  }

  @override
  String countdownSemantics(String prayer, int hours, int minutes) {
    return '$prayer dans $hours h $minutes min';
  }

  @override
  String get aboutPlatform => 'Plateforme';

  @override
  String get aboutRights => 'Tous droits réservés';

  @override
  String get updateAvailableTitle => 'Mise à jour disponible';

  @override
  String updateAvailableBody(String latest, String current) {
    return 'Nouvelle version : v$latest\nVersion actuelle : v$current';
  }

  @override
  String get updateLater => 'Plus tard';

  @override
  String get updateNow => 'Mettre à jour';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versets',
      one: '1 verset',
    );
    return '$_temp0';
  }

  @override
  String verseLabel(String surah, int number) {
    return '$surah · Verset $number';
  }

  @override
  String get textSize => 'Taille du texte';

  @override
  String get decreaseTextSize => 'Réduire le texte';

  @override
  String get increaseTextSize => 'Agrandir le texte';

  @override
  String get revelationMakkah => 'Mecquoise';

  @override
  String get revelationMadinah => 'Médinoise';

  @override
  String juzNumber(int number) {
    return 'Juz $number';
  }

  @override
  String noResultsFor(String query) {
    return 'Aucun résultat pour « $query ».';
  }

  @override
  String get removedFromFavorites => 'Retiré des favoris';

  @override
  String get undo => 'Annuler';

  @override
  String readingProgress(String surah, int percent) {
    return 'Progression dans $surah : $percent %';
  }

  @override
  String playVerse(int number) {
    return 'Écouter le verset $number';
  }

  @override
  String get pauseAudio => 'Pause';

  @override
  String get resumeAudio => 'Reprendre';

  @override
  String get stopAudio => 'Arrêter';

  @override
  String get bismillahTranslation =>
      'Au nom d\'Allah, le Tout Miséricordieux, le Très Miséricordieux.';

  @override
  String get surahSearchHint => 'Nom ou numéro de sourate';

  @override
  String playSurah(String surah) {
    return 'Écouter $surah';
  }

  @override
  String get audioDownloadedHint => 'Appui long pour supprimer';

  @override
  String get hadithEnglishBadge => 'EN';

  @override
  String get hadithEnglishOnly => 'Anglais uniquement';

  @override
  String hadithNumber(int number) {
    return 'Hadith $number';
  }

  @override
  String hadithPosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String hadithCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hadiths',
      one: '1 hadith',
      zero: '0 hadith',
    );
    return '$_temp0';
  }

  @override
  String get hadithCollections => 'Recueils';

  @override
  String get moreActions => 'Plus d’actions';

  @override
  String get qiblaPermissionRationale =>
      'Pour vous indiquer la direction de la Kaaba, l\'application a besoin de votre position. Elle sert uniquement sur votre appareil et n\'est jamais envoyée.';

  @override
  String get qiblaPermissionContinue => 'Continuer';

  @override
  String qiblaBearingSemantics(String bearing, String status) {
    return 'Cap Qibla $bearing degrés, $status';
  }

  @override
  String get previousMonth => 'Mois précédent';

  @override
  String get nextMonth => 'Mois suivant';

  @override
  String hijriMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Mouharram',
      'm2': 'Safar',
      'm3': 'Rabia al-awal',
      'm4': 'Rabia ath-thani',
      'm5': 'Joumada al-oula',
      'm6': 'Joumada ath-thania',
      'm7': 'Rajab',
      'm8': 'Chaabane',
      'm9': 'Ramadan',
      'm10': 'Chawwal',
      'm11': 'Dhou al-qida',
      'm12': 'Dhou al-hijja',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hijriMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Mouh',
      'm2': 'Saf',
      'm3': 'Rab I',
      'm4': 'Rab II',
      'm5': 'Jou I',
      'm6': 'Jou II',
      'm7': 'Raj',
      'm8': 'Chaa',
      'm9': 'Ram',
      'm10': 'Chaw',
      'm11': 'Qid',
      'm12': 'Hij',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String calendarDaySemantics(int day, String hijri) {
    return '$day, $hijri';
  }

  @override
  String get hadithDownloading => 'Téléchargement du recueil…';

  @override
  String hadithDownloadingPercent(int percent) {
    return 'Téléchargement du recueil… $percent %';
  }

  @override
  String get hadithDownloadOnce =>
      'Une seule fois : il restera disponible hors ligne.';
}
