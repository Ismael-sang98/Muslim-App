import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/startup_error_app.dart';

Future<void> main() async {
  final startupError = await bootstrap();
  runApp(
    startupError == null
        ? const ProviderScope(child: NamazVaktiApp())
        : StartupErrorApp(error: startupError),
  );
}
