import 'package:flutter/material.dart';

import '../core/api/app_exception.dart';
import '../core/api/error_messages.dart';
import '../l10n/app_localizations.dart';

/// Blocking screen shown when the app cannot start, e.g. an unreadable
/// user-data box (`HIVE_BOX_UNREADABLE`). Uses the device language since
/// the settings could not be read.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final AppException error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: Center(
              child: Text(
                errorMessage(AppLocalizations.of(context), error),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
