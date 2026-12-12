// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Prayer Times';

  @override
  String get nextPrayer => 'Next Prayer';

  @override
  String get today => 'Today';

  @override
  String get settings => 'Settings';

  @override
  String get city => 'City';

  @override
  String get language => 'Language';

  @override
  String get notifications => 'Notifications';

  @override
  String get reminderBefore => 'minutes before reminder';

  @override
  String get imsak => 'Fajr (Imsak)';

  @override
  String get gunes => 'Sunrise';

  @override
  String get ogle => 'Dhuhr';

  @override
  String get ikindi => 'Asr';

  @override
  String get aksam => 'Maghrib';

  @override
  String get yatsi => 'Isha';

  @override
  String get offlineMode => 'Offline Mode';

  @override
  String get refreshData => 'Refresh Data';

  @override
  String get selectCity => 'Select City';

  @override
  String get selectProvince => 'Select Province';

  @override
  String get selectDistrict => 'Select District';

  @override
  String selectDistrictIn(String province) {
    return 'Select District — $province';
  }

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get lightMode => 'Light Mode';

  @override
  String get systemMode => 'System Mode';

  @override
  String prayerTime(String prayer) {
    return '$prayer Time';
  }

  @override
  String minutes(int count) {
    return '$count minutes';
  }

  @override
  String get dataStale => 'Data may be outdated';

  @override
  String get noConnection => 'No internet connection';

  @override
  String get retry => 'Retry';

  @override
  String get welcome => 'Welcome';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get chooseCity => 'Choose your city';

  @override
  String get startApp => 'Get Started';

  @override
  String get calendar => 'Calendar';

  @override
  String get hijriDate => 'Hijri Date';

  @override
  String get province => 'Province';

  @override
  String get district => 'District';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get errorLoadingData => 'Error loading data';

  @override
  String get appVersion => 'App Version';

  @override
  String get home => 'Home';

  @override
  String get reminderDelay => 'Reminder Delay';

  @override
  String get notificationSound => 'Notification Sound';

  @override
  String get theme => 'Theme';

  @override
  String get about => 'About';

  @override
  String get noDataOffline =>
      'Prayer times are temporarily unavailable. Automatic update is in progress.';

  @override
  String get dataUpdated => 'Data updated';

  @override
  String prayerReminder(String prayer, int minutes) {
    return '$prayer prayer in $minutes minutes';
  }

  @override
  String get currentPrayer => 'Current Prayer';

  @override
  String get timeRemaining => 'Time Remaining';

  @override
  String get hijri => 'Hijri';

  @override
  String get gregorian => 'Gregorian';

  @override
  String get searchCity => 'Search city...';

  @override
  String get searchDistrict => 'Search district...';

  @override
  String get notificationEnabled => 'Notification on';

  @override
  String get notificationDisabled => 'Notification off';

  @override
  String get serverError => 'Server error. Please try again.';

  @override
  String get updateRequired => 'Application update required';

  @override
  String get permissionDenied => 'Notification permission denied';

  @override
  String get enableNotifications => 'Enable Notifications';

  @override
  String get minutesBefore5 => '5 minutes before';

  @override
  String get minutesBefore10 => '10 minutes before';

  @override
  String get minutesBefore15 => '15 minutes before';

  @override
  String get minutesBefore30 => '30 minutes before';

  @override
  String get sectionAppearance => 'APPEARANCE';

  @override
  String get sectionLanguage => 'LANGUAGE';

  @override
  String get sectionLocation => 'LOCATION';

  @override
  String get sectionReminder => 'REMINDER';

  @override
  String get sectionNotifications => 'NOTIFICATIONS';

  @override
  String get sectionAbout => 'ABOUT';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get notSelected => 'Not selected';

  @override
  String get aboutApp => 'About the app';

  @override
  String reminderDescription(int count) {
    return 'Get notified $count minutes before each prayer';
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
  String get searchHint => 'Search...';

  @override
  String get continueButton => 'Continue';

  @override
  String get badgeStale => 'Old';

  @override
  String get badgeOffline => 'Offline';

  @override
  String get exactAlarmsDisabled =>
      'Exact notifications disabled — Tap to enable';

  @override
  String get qiblaDirection => 'Qibla Direction';

  @override
  String get qiblaSubtitle => 'Find the direction of the Kaaba';

  @override
  String get verseOfTheDay => 'Verse of the Day';

  @override
  String get cityNotSelected => 'No city selected';

  @override
  String get explore => 'Explore';

  @override
  String get calendarSubtitle => 'Monthly prayer times';

  @override
  String get hadith => 'Hadith';

  @override
  String get hadithSubtitle => 'Read authentic collections';

  @override
  String get hadithOfTheDay => 'HADITH OF THE DAY';

  @override
  String get readMore => 'Read more';

  @override
  String get qibla => 'Qibla';

  @override
  String get locationPermissionNeeded =>
      'Location permission is required.\nGrant access to calculate the Qibla direction.';

  @override
  String get grantPermission => 'Grant Permission';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get qiblaLocationUnavailable =>
      'Couldn\'t get a reliable location. Try again in an open area.';

  @override
  String get qiblaLastKnownLocationWarning =>
      'Using your last known location. The direction may be approximate.';

  @override
  String get noMagnetometer => 'No magnetometer sensor found on this device.';

  @override
  String get kaabaMecca => 'Kaaba • Mecca';

  @override
  String get kaabaDirection => 'KAABA DIRECTION';

  @override
  String get facingQibla => 'You are facing the Qibla';

  @override
  String get rotatePhone => 'Rotate your phone';

  @override
  String get quran => 'Quran';

  @override
  String get quranSearchHint => 'Search or type 2:255';

  @override
  String get surahs => 'Surahs';

  @override
  String get verses => 'Verses';

  @override
  String get juz => 'Juz';

  @override
  String get continueReading => 'Continue reading';

  @override
  String get connectionError => 'Connection error.';

  @override
  String get connectionErrorCheckInternet =>
      'Connection error.\nPlease check your internet connection.';

  @override
  String get connectionErrorRetry => 'Connection error. Please try again.';

  @override
  String get noVerseResults => 'No verses found.';

  @override
  String get goDirectly => 'Go directly';

  @override
  String get copyArabic => 'Copy Arabic text';

  @override
  String get copyTranslation => 'Copy translation';

  @override
  String get copied => 'Copied!';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get loadingError => 'Loading error';

  @override
  String get favorites => 'Favorites';

  @override
  String get noFavoritesYet => 'You haven\'t added any favorites yet.';

  @override
  String get favoritesHint => 'Long-press a verse to add it to favorites.';

  @override
  String get reciter => 'Reciter';

  @override
  String get hadithSearchHint => 'Search (text or no.)...';

  @override
  String get chapters => 'Chapters';

  @override
  String get hadithsLabel => 'hadiths';

  @override
  String get collectionUnavailableInLang =>
      'This collection is not available in the selected language — showing English';

  @override
  String get noResults => 'No results found';

  @override
  String get noFavoriteHadith => 'No favorite hadiths yet';

  @override
  String get favoriteHadithHint => 'Tap ⭐ to add a hadith to your favorites';

  @override
  String get errorTimeout => 'The request timed out. Please try again.';

  @override
  String get errorNoInternet => 'No internet connection. You are offline.';

  @override
  String errorServer(int code) {
    return 'Server error ($code).';
  }

  @override
  String get fontSize => 'Font Size';

  @override
  String resumeReadingAt(int number) {
    return 'Continue where you left off · #$number';
  }

  @override
  String get favorite => 'Favorite';

  @override
  String get favorited => 'Favorited';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get dataSource => 'Data source';

  @override
  String get developer => 'Developer';

  @override
  String get contact => 'Contact';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get locating => 'Locating…';

  @override
  String get locationServiceOff =>
      'Location services are off. Please turn them on.';

  @override
  String get locationPermissionDenied => 'Location permission denied.';

  @override
  String get cityNotDetected =>
      'Couldn\'t detect your city automatically, please select it manually.';

  @override
  String get locationError => 'Couldn\'t get your location.';

  @override
  String get locationOpenSettings =>
      'Location permission is off. Enable it in Settings.';

  @override
  String cityDetected(String city) {
    return '$city selected';
  }

  @override
  String get persistentChannelName => 'Next Prayer';

  @override
  String get persistentChannelDescription => 'Shows the next prayer time';

  @override
  String get prayerChannelName => 'Prayer notifications';

  @override
  String get prayerChannelDescription =>
      'Prayer reminders and prayer-time alerts';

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
    return 'In $duration';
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
    return '🕌 $prayer Time';
  }

  @override
  String notifReminderBody(String prayer, int minutes) {
    return '$minutes minutes until $prayer prayer';
  }

  @override
  String notifAtTimeTitle(String prayer) {
    return '🕌 $prayer Time Has Come';
  }

  @override
  String notifAtTimeBody(String prayer) {
    return 'It\'s time for $prayer prayer';
  }

  @override
  String audioVerse(int number) {
    return 'Verse $number';
  }

  @override
  String get openCurrentVerse => 'Open the verse being played';

  @override
  String get quranAudio => 'Quran Audio';

  @override
  String get resumeListening => 'Resume listening';

  @override
  String get fullSurahRecitation => 'Complete surah recitation';

  @override
  String get audioUnavailable => 'Unavailable for this reciter';

  @override
  String get downloadForOffline => 'Download for offline listening';

  @override
  String get cancelDownload => 'Cancel download';

  @override
  String downloadProgress(int percent) {
    return 'Downloading · $percent%';
  }

  @override
  String get availableOffline => 'Available offline';

  @override
  String get deleteDownload => 'Delete downloaded file';

  @override
  String downloadComplete(String surah) {
    return '$surah downloaded';
  }

  @override
  String get downloadFailed => 'Download failed. Check your connection.';

  @override
  String get downloadDeleted => 'Downloaded file deleted';

  @override
  String get deleteDownloadedSurahTitle => 'Delete downloaded surah?';

  @override
  String deleteDownloadedSurahMessage(String surah) {
    return 'The downloaded audio for $surah will be removed from this device.';
  }

  @override
  String get delete => 'Delete';

  @override
  String get manageDownloads => 'Manage downloads';

  @override
  String get quranDownloads => 'Quran Downloads';

  @override
  String get wifiOnlyDownloads => 'Download over Wi-Fi only';

  @override
  String get wifiOnlyDownloadsDescription => 'Prevents mobile data usage';

  @override
  String get selectAll => 'Select all';

  @override
  String get deselectAll => 'Clear selection';

  @override
  String selectedSurahsCount(int count) {
    return '$count surahs selected';
  }

  @override
  String get confirmBatchDownloadTitle => 'Start downloading?';

  @override
  String confirmBatchDownloadMessage(int count, String size) {
    return '$count surahs will be downloaded. Estimated size: $size.';
  }

  @override
  String get startDownload => 'Start';

  @override
  String get wifiRequiredForDownloads =>
      'A Wi-Fi connection is required. Try again after connecting.';

  @override
  String get deleteAllDownloads => 'Delete all downloads';

  @override
  String get confirmDeleteAllDownloads =>
      'All surahs downloaded for this reciter will be removed from this device.';

  @override
  String get allDownloadsDeleted => 'All downloads deleted';

  @override
  String downloadedSurahsCount(int count) {
    return '$count surahs offline';
  }

  @override
  String storageUsed(String size) {
    return 'Storage used: $size';
  }

  @override
  String get allSurahs => 'All';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get notDownloaded => 'Not downloaded';

  @override
  String get downloadingNow => 'Downloading now';

  @override
  String estimatedSize(String size) {
    return 'Estimated size: $size';
  }

  @override
  String get download => 'Download';

  @override
  String get downloadQueue => 'Download queue';

  @override
  String downloadQueueCompleted(int count) {
    return '$count surahs downloaded';
  }

  @override
  String get waitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get downloadPausedAfterError => 'Download paused — try again';

  @override
  String get downloadQueuePaused => 'Download queue paused';

  @override
  String batchDownloadCount(int completed, int total) {
    return '$completed/$total completed';
  }

  @override
  String get pauseDownloads => 'Pause downloads';

  @override
  String get resumeDownloads => 'Resume downloads';

  @override
  String get cancelAllDownloads => 'Cancel all downloads';

  @override
  String get loading => 'Loading…';

  @override
  String get close => 'Close';

  @override
  String get downloadNotificationChannelDescription =>
      'Offline Quran audio downloads in the background';

  @override
  String get downloadsCompletedNotification => 'Selected surahs downloaded';

  @override
  String insufficientStorageForDownloads(String required, String available) {
    return 'Not enough storage. Required: $required, available: $available.';
  }

  @override
  String get errorRateLimited =>
      'Too many requests. Retrying in a few minutes.';

  @override
  String get errorDiyanetStructure =>
      'The official source has changed. An update is required.';

  @override
  String get errorQuranUnavailable =>
      'Online Quran content is unavailable in this version.';

  @override
  String get errorStorage => 'Unable to read the app\'s data.';

  @override
  String get downloadAlreadyQueued => 'This surah is already being downloaded.';

  @override
  String get queuedForDownload => 'Queued';

  @override
  String get navHome => 'Home';

  @override
  String get navQuran => 'Quran';

  @override
  String get navExplore => 'Explore';

  @override
  String get navSettings => 'Settings';

  @override
  String get showAllPrayers => 'All prayer times';

  @override
  String get hideAllPrayers => 'Hide prayer times';

  @override
  String prayerTomorrow(String prayer) {
    return '$prayer · Tomorrow';
  }

  @override
  String countdownSemantics(String prayer, int hours, int minutes) {
    return '$prayer in $hours h $minutes min';
  }

  @override
  String get aboutPlatform => 'Platform';

  @override
  String get aboutRights => 'All rights reserved';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateAvailableBody(String latest, String current) {
    return 'New version: v$latest\nCurrent version: v$current';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateNow => 'Update';

  @override
  String versesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String verseLabel(String surah, int number) {
    return '$surah · Verse $number';
  }

  @override
  String get textSize => 'Text size';

  @override
  String get decreaseTextSize => 'Smaller text';

  @override
  String get increaseTextSize => 'Larger text';

  @override
  String get revelationMakkah => 'Meccan';

  @override
  String get revelationMadinah => 'Medinan';

  @override
  String juzNumber(int number) {
    return 'Juz $number';
  }

  @override
  String noResultsFor(String query) {
    return 'No results for \"$query\".';
  }

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get undo => 'Undo';

  @override
  String readingProgress(String surah, int percent) {
    return 'Progress in $surah: $percent%';
  }

  @override
  String playVerse(int number) {
    return 'Listen to verse $number';
  }

  @override
  String get pauseAudio => 'Pause';

  @override
  String get resumeAudio => 'Resume';

  @override
  String get stopAudio => 'Stop';

  @override
  String get bismillahTranslation =>
      'In the name of Allah, the Entirely Merciful, the Especially Merciful.';

  @override
  String get surahSearchHint => 'Surah name or number';

  @override
  String playSurah(String surah) {
    return 'Listen to $surah';
  }

  @override
  String get audioDownloadedHint => 'Long-press to delete';

  @override
  String get hadithEnglishBadge => 'EN';

  @override
  String get hadithEnglishOnly => 'English only';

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
    );
    return '$_temp0';
  }

  @override
  String get hadithCollections => 'Collections';

  @override
  String get moreActions => 'More actions';

  @override
  String get qiblaPermissionRationale =>
      'To point you towards the Kaaba, the app needs your location. It is only used on your device and never sent anywhere.';

  @override
  String get qiblaPermissionContinue => 'Continue';

  @override
  String qiblaBearingSemantics(String bearing, String status) {
    return 'Qibla bearing $bearing degrees, $status';
  }

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String hijriMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muharram',
      'm2': 'Safar',
      'm3': 'Rabi al-Awwal',
      'm4': 'Rabi al-Thani',
      'm5': 'Jumada al-Ula',
      'm6': 'Jumada al-Akhirah',
      'm7': 'Rajab',
      'm8': 'Shaban',
      'm9': 'Ramadan',
      'm10': 'Shawwal',
      'm11': 'Dhu al-Qadah',
      'm12': 'Dhu al-Hijjah',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hijriMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muh',
      'm2': 'Saf',
      'm3': 'Rab I',
      'm4': 'Rab II',
      'm5': 'Jum I',
      'm6': 'Jum II',
      'm7': 'Raj',
      'm8': 'Sha',
      'm9': 'Ram',
      'm10': 'Shaw',
      'm11': 'Qad',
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
  String get hadithDownloading => 'Downloading the collection…';

  @override
  String hadithDownloadingPercent(int percent) {
    return 'Downloading the collection… $percent%';
  }

  @override
  String get hadithDownloadOnce =>
      'Only once: it will then be available offline.';
}
