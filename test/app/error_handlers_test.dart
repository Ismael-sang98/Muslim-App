import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/app/error_handlers.dart';

void main() {
  test('DEF-18: uncaught errors are handled instead of crashing', () {
    final previousFlutter = FlutterError.onError;
    final previousPlatform = PlatformDispatcher.instance.onError;
    final previousPresenter = FlutterError.presentError;
    final presented = <FlutterErrorDetails>[];
    FlutterError.presentError = presented.add;
    addTearDown(() {
      FlutterError.onError = previousFlutter;
      PlatformDispatcher.instance.onError = previousPlatform;
      FlutterError.presentError = previousPresenter;
    });

    installErrorHandlers();

    final details = FlutterErrorDetails(exception: StateError('build'));
    FlutterError.onError!(details);
    // Debug builds still surface the error in the console.
    expect(presented, [details]);

    final handled = PlatformDispatcher.instance.onError!(
      StateError('async'),
      StackTrace.current,
    );
    expect(handled, isTrue);
  });
}
