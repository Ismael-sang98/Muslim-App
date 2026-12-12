import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/prayer_key.dart';

/// Material icon of each prayer (docs/05 §1.3): no emoji, no bitmap.
IconData prayerIcon(PrayerKey key) => switch (key) {
  PrayerKey.imsak => Icons.brightness_3_rounded,
  PrayerKey.gunes => Icons.wb_sunny_rounded,
  PrayerKey.ogle => Icons.light_mode_rounded,
  PrayerKey.ikindi => Icons.wb_cloudy_outlined,
  PrayerKey.aksam => Icons.wb_twilight_rounded,
  PrayerKey.yatsi => Icons.nights_stay_rounded,
};

/// Colour of each prayer (docs/05 §1.3).
Color prayerColor(PrayerKey key) => switch (key) {
  PrayerKey.imsak => AppColors.prayerImsak,
  PrayerKey.gunes => AppColors.prayerGunes,
  PrayerKey.ogle => AppColors.prayerOgle,
  PrayerKey.ikindi => AppColors.prayerIkindi,
  PrayerKey.aksam => AppColors.prayerAksam,
  PrayerKey.yatsi => AppColors.prayerYatsi,
};
