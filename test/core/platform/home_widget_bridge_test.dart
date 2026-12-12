import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/platform/home_widget_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('home_widget');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'DEF-24: widgets are refreshed by their fully qualified class name',
    () async {
      await const HomeWidgetBridge().push({'city': 'MUŞ'});

      final updates = calls.where((c) => c.method == 'updateWidget').toList();
      expect(updates.map((c) => (c.arguments as Map)['qualifiedAndroidName']), [
        'com.example.namaz_vakti.NextPrayerWidgetProvider',
        'com.example.namaz_vakti.PrayerTimesWidgetProvider',
      ]);
    },
  );

  test('DEF-24: each qualified name matches a Kotlin provider class', () {
    for (final name in HomeWidgetBridge.providers) {
      final dot = name.lastIndexOf('.');
      final package = name.substring(0, dot);
      final path =
          'android/app/src/main/kotlin/${package.replaceAll('.', '/')}/'
          '${name.substring(dot + 1)}.kt';
      final source = File(path).readAsStringSync();
      expect(source, contains('package $package\n'), reason: path);
      expect(source, contains('class ${name.substring(dot + 1)} '));
    }
  });
}
