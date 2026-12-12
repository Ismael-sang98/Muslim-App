// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Namaz Vakitleri';

  @override
  String get nextPrayer => 'Sonraki Namaz';

  @override
  String get today => 'Bugün';

  @override
  String get settings => 'Ayarlar';

  @override
  String get city => 'Şehir';

  @override
  String get language => 'Dil';

  @override
  String get notifications => 'Bildirimler';

  @override
  String get reminderBefore => 'dakika önce hatırlat';

  @override
  String get imsak => 'İmsak';

  @override
  String get gunes => 'Güneş';

  @override
  String get ogle => 'Öğle';

  @override
  String get ikindi => 'İkindi';

  @override
  String get aksam => 'Akşam';

  @override
  String get yatsi => 'Yatsı';

  @override
  String get offlineMode => 'Çevrimdışı Mod';

  @override
  String get refreshData => 'Verileri Yenile';

  @override
  String get selectCity => 'Şehir Seç';

  @override
  String get selectProvince => 'İl Seç';

  @override
  String get selectDistrict => 'İlçe Seç';

  @override
  String selectDistrictIn(String province) {
    return '$province — İlçe Seç';
  }

  @override
  String get darkMode => 'Karanlık Mod';

  @override
  String get lightMode => 'Aydınlık Mod';

  @override
  String get systemMode => 'Sistem Modu';

  @override
  String prayerTime(String prayer) {
    return '$prayer Vakti';
  }

  @override
  String minutes(int count) {
    return '$count dakika';
  }

  @override
  String get dataStale => 'Veriler güncel olmayabilir';

  @override
  String get noConnection => 'İnternet bağlantısı yok';

  @override
  String get retry => 'Tekrar Dene';

  @override
  String get welcome => 'Hoş Geldiniz';

  @override
  String get chooseLanguage => 'Dil seçin';

  @override
  String get chooseCity => 'Şehrinizi seçin';

  @override
  String get startApp => 'Başla';

  @override
  String get calendar => 'Takvim';

  @override
  String get hijriDate => 'Hicri Tarih';

  @override
  String get province => 'İl';

  @override
  String get district => 'İlçe';

  @override
  String get save => 'Kaydet';

  @override
  String get cancel => 'İptal';

  @override
  String get errorLoadingData => 'Veri yüklenirken hata oluştu';

  @override
  String get appVersion => 'Uygulama Sürümü';

  @override
  String get home => 'Ana Sayfa';

  @override
  String get reminderDelay => 'Hatırlatma Süresi';

  @override
  String get notificationSound => 'Bildirim Sesi';

  @override
  String get theme => 'Tema';

  @override
  String get about => 'Hakkında';

  @override
  String get noDataOffline =>
      'Namaz vakitleri geçici olarak kullanılamıyor. Otomatik güncelleme sürüyor.';

  @override
  String get dataUpdated => 'Veriler güncellendi';

  @override
  String prayerReminder(String prayer, int minutes) {
    return '$prayer vakti $minutes dakika sonra';
  }

  @override
  String get currentPrayer => 'Mevcut Namaz';

  @override
  String get timeRemaining => 'Kalan Süre';

  @override
  String get hijri => 'Hicri';

  @override
  String get gregorian => 'Miladi';

  @override
  String get searchCity => 'Şehir ara...';

  @override
  String get searchDistrict => 'İlçe ara...';

  @override
  String get notificationEnabled => 'Bildirim açık';

  @override
  String get notificationDisabled => 'Bildirim kapalı';

  @override
  String get serverError => 'Sunucu hatası. Lütfen tekrar deneyin.';

  @override
  String get updateRequired => 'Uygulama güncellemesi gerekli';

  @override
  String get permissionDenied => 'Bildirim izni reddedildi';

  @override
  String get enableNotifications => 'Bildirimleri Etkinleştir';

  @override
  String get minutesBefore5 => '5 dakika önce';

  @override
  String get minutesBefore10 => '10 dakika önce';

  @override
  String get minutesBefore15 => '15 dakika önce';

  @override
  String get minutesBefore30 => '30 dakika önce';

  @override
  String get sectionAppearance => 'GÖRÜNÜM';

  @override
  String get sectionLanguage => 'DİL';

  @override
  String get sectionLocation => 'KONUM';

  @override
  String get sectionReminder => 'HATIRLATMA';

  @override
  String get sectionNotifications => 'BİLDİRİMLER';

  @override
  String get sectionAbout => 'HAKKINDA';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get notSelected => 'Seçilmedi';

  @override
  String get aboutApp => 'Uygulama hakkında';

  @override
  String reminderDescription(int count) {
    return 'Her namazdan $count dakika önce bildirim alın';
  }

  @override
  String minutesShort(int count) {
    return '$count dk';
  }

  @override
  String get langTurkish => 'Türkçe';

  @override
  String get langEnglish => 'English';

  @override
  String get langFrench => 'Français';

  @override
  String get searchHint => 'Ara...';

  @override
  String get continueButton => 'Devam';

  @override
  String get badgeStale => 'Eski';

  @override
  String get badgeOffline => 'Çevrimdışı';

  @override
  String get exactAlarmsDisabled =>
      'Tam zamanlı bildirimler kapalı — Etkinleştirmek için dokunun';

  @override
  String get qiblaDirection => 'Kıble Yönü';

  @override
  String get qiblaSubtitle => 'Kabe\'nin yönünü bul';

  @override
  String get verseOfTheDay => 'Günün Ayeti';

  @override
  String get cityNotSelected => 'Şehir seçilmedi';

  @override
  String get explore => 'Keşfet';

  @override
  String get calendarSubtitle => 'Aylık namaz vakitleri';

  @override
  String get hadith => 'Hadis';

  @override
  String get hadithSubtitle => 'Sahih koleksiyonları oku';

  @override
  String get hadithOfTheDay => 'GÜNÜN HADİSİ';

  @override
  String get readMore => 'Devamını oku';

  @override
  String get qibla => 'Kıble';

  @override
  String get locationPermissionNeeded =>
      'Konum iznine ihtiyaç var.\nKıble yönünü hesaplamak için izin verin.';

  @override
  String get grantPermission => 'İzin Ver';

  @override
  String get openSettings => 'Ayarları Aç';

  @override
  String get qiblaLocationUnavailable =>
      'Güvenilir konumunuz alınamadı. Açık bir alanda tekrar deneyin.';

  @override
  String get qiblaLastKnownLocationWarning =>
      'Son bilinen konum kullanılıyor. Yön yaklaşık olabilir.';

  @override
  String get noMagnetometer => 'Bu cihazda manyetometre sensörü bulunamadı.';

  @override
  String get kaabaMecca => 'Kâbe • Mekke';

  @override
  String get kaabaDirection => 'KÂBE YÖNÜ';

  @override
  String get facingQibla => 'Kıbleye dönüyorsunuz';

  @override
  String get rotatePhone => 'Telefonu döndürün';

  @override
  String get quran => 'Kuran';

  @override
  String get quranSearchHint => 'Ara veya 2:255 yaz';

  @override
  String get surahs => 'Sureler';

  @override
  String get verses => 'Ayetler';

  @override
  String get juz => 'Cüz';

  @override
  String get continueReading => 'Kaldığın yerden devam et';

  @override
  String get connectionError => 'Bağlantı hatası.';

  @override
  String get connectionErrorCheckInternet =>
      'Bağlantı hatası.\nLütfen internet bağlantınızı kontrol edin.';

  @override
  String get connectionErrorRetry => 'Bağlantı hatası. Lütfen tekrar deneyin.';

  @override
  String get noVerseResults => 'Ayet sonucu bulunamadı.';

  @override
  String get goDirectly => 'Doğrudan git';

  @override
  String get copyArabic => 'Arapça metni kopyala';

  @override
  String get copyTranslation => 'Tercümeyi kopyala';

  @override
  String get copied => 'Kopyalandı!';

  @override
  String get removeFromFavorites => 'Favorilerden çıkar';

  @override
  String get addToFavorites => 'Favorilere ekle';

  @override
  String get loadingError => 'Yükleme hatası';

  @override
  String get favorites => 'Favoriler';

  @override
  String get noFavoritesYet => 'Henüz favori eklemediniz.';

  @override
  String get favoritesHint =>
      'Bir ayete uzun basarak favorilere ekleyebilirsiniz.';

  @override
  String get reciter => 'Okuyucu';

  @override
  String get hadithSearchHint => 'Ara (metin veya no)...';

  @override
  String get chapters => 'Bölümler';

  @override
  String get hadithsLabel => 'hadis';

  @override
  String get collectionUnavailableInLang =>
      'Bu koleksiyon seçilen dilde mevcut değil — İngilizce gösteriliyor';

  @override
  String get noResults => 'Sonuç bulunamadı';

  @override
  String get noFavoriteHadith => 'Henüz favori hadis yok';

  @override
  String get favoriteHadithHint =>
      'Bir hadisi favorilere eklemek için ⭐ simgesine dokunun';

  @override
  String get errorTimeout =>
      'İstek zaman aşımına uğradı. Lütfen tekrar deneyin.';

  @override
  String get errorNoInternet =>
      'İnternet bağlantısı yok. Çevrimdışı modda çalışıyorsunuz.';

  @override
  String errorServer(int code) {
    return 'Sunucu hatası ($code).';
  }

  @override
  String get fontSize => 'Yazı Boyutu';

  @override
  String resumeReadingAt(int number) {
    return 'Kaldığınız yerden devam edin · #$number';
  }

  @override
  String get favorite => 'Favori';

  @override
  String get favorited => 'Favoride';

  @override
  String get copy => 'Kopyala';

  @override
  String get share => 'Paylaş';

  @override
  String get previous => 'Önceki';

  @override
  String get next => 'Sonraki';

  @override
  String get dataSource => 'Veri kaynağı';

  @override
  String get developer => 'Geliştirici';

  @override
  String get contact => 'İletişim';

  @override
  String get useMyLocation => 'Konumumu kullan';

  @override
  String get locating => 'Konum belirleniyor…';

  @override
  String get locationServiceOff => 'Konum servisi kapalı. Lütfen açın.';

  @override
  String get locationPermissionDenied => 'Konum izni reddedildi.';

  @override
  String get cityNotDetected => 'Şehir otomatik bulunamadı, lütfen elle seçin.';

  @override
  String get locationError => 'Konum alınamadı.';

  @override
  String get locationOpenSettings =>
      'Konum izni kapalı. Ayarlardan etkinleştirin.';

  @override
  String cityDetected(String city) {
    return '$city seçildi';
  }

  @override
  String get persistentChannelName => 'Sonraki Namaz';

  @override
  String get persistentChannelDescription => 'Sonraki namaz vaktini gösterir';

  @override
  String get prayerChannelName => 'Namaz Bildirimleri';

  @override
  String get prayerChannelDescription =>
      'Namaz vakti hatırlatmaları ve vakit bildirimleri';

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
    return '$duration kaldı';
  }

  @override
  String persistentDurationHoursMinutes(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String persistentDurationMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String notifReminderTitle(String prayer) {
    return '🕌 $prayer Vakti';
  }

  @override
  String notifReminderBody(String prayer, int minutes) {
    return '$prayer namazına $minutes dakika kaldı';
  }

  @override
  String notifAtTimeTitle(String prayer) {
    return '🕌 $prayer Vakti Girdi';
  }

  @override
  String notifAtTimeBody(String prayer) {
    return '$prayer namazının vakti geldi';
  }

  @override
  String audioVerse(int number) {
    return 'Ayet $number';
  }

  @override
  String get openCurrentVerse => 'Dinlenen ayeti aç';

  @override
  String get quranAudio => 'Kur\'an Sesi';

  @override
  String get resumeListening => 'Son dinlemeye devam et';

  @override
  String get fullSurahRecitation => 'Surelerin tam sesli okuması';

  @override
  String get audioUnavailable => 'Bu okuyucu için mevcut değil';

  @override
  String get downloadForOffline => 'Çevrimdışı dinlemek için indir';

  @override
  String get cancelDownload => 'İndirmeyi iptal et';

  @override
  String downloadProgress(int percent) {
    return 'İndiriliyor · %$percent';
  }

  @override
  String get availableOffline => 'Çevrimdışı kullanılabilir';

  @override
  String get deleteDownload => 'İndirilen dosyayı sil';

  @override
  String downloadComplete(String surah) {
    return '$surah indirildi';
  }

  @override
  String get downloadFailed =>
      'İndirme başarısız oldu. Bağlantınızı kontrol edin.';

  @override
  String get downloadDeleted => 'İndirilen dosya silindi';

  @override
  String get deleteDownloadedSurahTitle => 'İndirilen sure silinsin mi?';

  @override
  String deleteDownloadedSurahMessage(String surah) {
    return '$surah için indirilen ses dosyası cihazdan silinecek.';
  }

  @override
  String get delete => 'Sil';

  @override
  String get manageDownloads => 'İndirmeleri yönet';

  @override
  String get quranDownloads => 'Kur\'an İndirmeleri';

  @override
  String get wifiOnlyDownloads => 'Yalnızca Wi-Fi ile indir';

  @override
  String get wifiOnlyDownloadsDescription => 'Mobil veri kullanımını önler';

  @override
  String get selectAll => 'Tümünü seç';

  @override
  String get deselectAll => 'Seçimi kaldır';

  @override
  String selectedSurahsCount(int count) {
    return '$count sure seçildi';
  }

  @override
  String get confirmBatchDownloadTitle => 'İndirme başlatılsın mı?';

  @override
  String confirmBatchDownloadMessage(int count, String size) {
    return '$count sure indirilecek. Tahmini boyut: $size.';
  }

  @override
  String get startDownload => 'Başlat';

  @override
  String get wifiRequiredForDownloads =>
      'Wi-Fi bağlantısı gerekli. Bağlandıktan sonra tekrar deneyin.';

  @override
  String get deleteAllDownloads => 'Tüm indirmeleri sil';

  @override
  String get confirmDeleteAllDownloads =>
      'Bu okuyucu için indirilen tüm sureler cihazdan silinecek.';

  @override
  String get allDownloadsDeleted => 'Tüm indirmeler silindi';

  @override
  String downloadedSurahsCount(int count) {
    return '$count sure çevrimdışı';
  }

  @override
  String storageUsed(String size) {
    return 'Kullanılan alan: $size';
  }

  @override
  String get allSurahs => 'Tümü';

  @override
  String get downloaded => 'İndirilenler';

  @override
  String get notDownloaded => 'İndirilmeyenler';

  @override
  String get downloadingNow => 'Şimdi indiriliyor';

  @override
  String estimatedSize(String size) {
    return 'Tahmini boyut: $size';
  }

  @override
  String get download => 'İndir';

  @override
  String get downloadQueue => 'İndirme sırası';

  @override
  String downloadQueueCompleted(int count) {
    return '$count sure indirildi';
  }

  @override
  String get waitingForWifi => 'Wi-Fi bağlantısı bekleniyor';

  @override
  String get downloadPausedAfterError =>
      'İndirme duraklatıldı — tekrar deneyin';

  @override
  String get downloadQueuePaused => 'İndirme sırası duraklatıldı';

  @override
  String batchDownloadCount(int completed, int total) {
    return '$completed/$total tamamlandı';
  }

  @override
  String get pauseDownloads => 'İndirmeleri duraklat';

  @override
  String get resumeDownloads => 'İndirmelere devam et';

  @override
  String get cancelAllDownloads => 'Tüm indirmeleri iptal et';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get close => 'Kapat';

  @override
  String get downloadNotificationChannelDescription =>
      'Arka planda çevrimdışı Kur\'an sesi indirmeleri';

  @override
  String get downloadsCompletedNotification => 'Seçilen sureler indirildi';

  @override
  String insufficientStorageForDownloads(String required, String available) {
    return 'Yeterli alan yok. Gerekli: $required, kullanılabilir: $available.';
  }

  @override
  String get errorRateLimited =>
      'Çok fazla istek. Birkaç dakika içinde yeniden denenecek.';

  @override
  String get errorDiyanetStructure =>
      'Resmî kaynak değişti. Bir güncelleme gerekiyor.';

  @override
  String get errorQuranUnavailable =>
      'Çevrimiçi Kur\'an içeriği bu sürümde kullanılamıyor.';

  @override
  String get errorStorage => 'Uygulama verileri okunamıyor.';

  @override
  String get downloadAlreadyQueued => 'Bu sure zaten indiriliyor.';

  @override
  String get queuedForDownload => 'Sırada';

  @override
  String get navHome => 'Ana sayfa';

  @override
  String get navQuran => 'Kur\'an';

  @override
  String get navExplore => 'Keşfet';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get showAllPrayers => 'Tüm vakitler';

  @override
  String get hideAllPrayers => 'Vakitleri gizle';

  @override
  String prayerTomorrow(String prayer) {
    return '$prayer · Yarın';
  }

  @override
  String countdownSemantics(String prayer, int hours, int minutes) {
    return '$prayer vaktine $hours sa $minutes dk';
  }

  @override
  String get aboutPlatform => 'Platform';

  @override
  String get aboutRights => 'Tüm hakları saklıdır';

  @override
  String get updateAvailableTitle => 'Güncelleme mevcut';

  @override
  String updateAvailableBody(String latest, String current) {
    return 'Yeni sürüm: v$latest\nMevcut sürüm: v$current';
  }

  @override
  String get updateLater => 'Daha sonra';

  @override
  String get updateNow => 'Güncelle';

  @override
  String versesCount(int count) {
    return '$count ayet';
  }

  @override
  String verseLabel(String surah, int number) {
    return '$surah · $number. ayet';
  }

  @override
  String get textSize => 'Yazı boyutu';

  @override
  String get decreaseTextSize => 'Yazıyı küçült';

  @override
  String get increaseTextSize => 'Yazıyı büyüt';

  @override
  String get revelationMakkah => 'Mekki';

  @override
  String get revelationMadinah => 'Medeni';

  @override
  String juzNumber(int number) {
    return '$number. Cüz';
  }

  @override
  String noResultsFor(String query) {
    return '\"$query\" için sonuç bulunamadı.';
  }

  @override
  String get removedFromFavorites => 'Favorilerden çıkarıldı';

  @override
  String get undo => 'Geri al';

  @override
  String readingProgress(String surah, int percent) {
    return '$surah suresinde ilerleme: %$percent';
  }

  @override
  String playVerse(int number) {
    return '$number. ayeti dinle';
  }

  @override
  String get pauseAudio => 'Duraklat';

  @override
  String get resumeAudio => 'Devam et';

  @override
  String get stopAudio => 'Durdur';

  @override
  String get bismillahTranslation => 'Rahmân ve Rahîm olan Allah\'ın adıyla.';

  @override
  String get surahSearchHint => 'Sure adı veya numarası';

  @override
  String playSurah(String surah) {
    return '$surah suresini dinle';
  }

  @override
  String get audioDownloadedHint => 'Silmek için basılı tutun';

  @override
  String get hadithEnglishBadge => 'EN';

  @override
  String get hadithEnglishOnly => 'Yalnızca İngilizce';

  @override
  String hadithNumber(int number) {
    return 'Hadis $number';
  }

  @override
  String hadithPosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String hadithCount(int count) {
    return '$count hadis';
  }

  @override
  String get hadithCollections => 'Koleksiyonlar';

  @override
  String get moreActions => 'Diğer işlemler';

  @override
  String get qiblaPermissionRationale =>
      'Kâbe\'nin yönünü göstermek için uygulamanın konumunuza ihtiyacı var. Konumunuz yalnızca cihazınızda kullanılır, hiçbir yere gönderilmez.';

  @override
  String get qiblaPermissionContinue => 'Devam et';

  @override
  String qiblaBearingSemantics(String bearing, String status) {
    return 'Kıble yönü $bearing derece, $status';
  }

  @override
  String get previousMonth => 'Önceki ay';

  @override
  String get nextMonth => 'Sonraki ay';

  @override
  String hijriMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muharrem',
      'm2': 'Safer',
      'm3': 'Rebiülevvel',
      'm4': 'Rebiülahir',
      'm5': 'Cemaziyelevvel',
      'm6': 'Cemaziyelahir',
      'm7': 'Recep',
      'm8': 'Şaban',
      'm9': 'Ramazan',
      'm10': 'Şevval',
      'm11': 'Zilkade',
      'm12': 'Zilhicce',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hijriMonthShort(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'Muh',
      'm2': 'Saf',
      'm3': 'R.Ev',
      'm4': 'R.Ah',
      'm5': 'C.Ev',
      'm6': 'C.Ah',
      'm7': 'Rec',
      'm8': 'Şab',
      'm9': 'Ram',
      'm10': 'Şev',
      'm11': 'Zlk',
      'm12': 'Zlh',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String calendarDaySemantics(int day, String hijri) {
    return '$day, $hijri';
  }

  @override
  String get hadithDownloading => 'Koleksiyon indiriliyor…';

  @override
  String hadithDownloadingPercent(int percent) {
    return 'Koleksiyon indiriliyor… %$percent';
  }

  @override
  String get hadithDownloadOnce =>
      'Yalnızca bir kez: ardından çevrimdışı kullanılabilir.';
}
