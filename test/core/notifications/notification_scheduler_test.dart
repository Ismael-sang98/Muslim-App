import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/notifications/notification_scheduler.dart';

void main() {
  group('NotificationScheduler (TX-03)', () {
    late List<ScheduleScope> runs;
    late List<Completer<void>> gates;
    late int concurrent;
    late int maxConcurrent;
    late NotificationScheduler scheduler;

    setUp(() {
      runs = [];
      gates = [];
      concurrent = 0;
      maxConcurrent = 0;
      scheduler = NotificationScheduler((scope) async {
        runs.add(scope);
        concurrent++;
        if (concurrent > maxConcurrent) maxConcurrent = concurrent;
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        concurrent--;
      });
    });

    test('DEF-03: 3 close requests ⇒ 2 runs, never concurrent', () async {
      final first = scheduler.request();
      final second = scheduler.request(ScheduleScope.persistentOnly);
      final third = scheduler.request();
      await pumpEventQueue();
      expect(runs, [ScheduleScope.full]);
      expect(scheduler.isRunning, isTrue);

      gates[0].complete();
      await pumpEventQueue();
      expect(runs, hasLength(2));
      gates[1].complete();
      await Future.wait([first, second, third]);

      expect(runs, hasLength(2));
      expect(maxConcurrent, 1);
      expect(scheduler.isRunning, isFalse);
    });

    test('coalesced scopes keep the widest one', () async {
      final first = scheduler.request(ScheduleScope.persistentOnly);
      final second = scheduler.request(ScheduleScope.persistentOnly);
      final third = scheduler.request();
      await pumpEventQueue();
      gates[0].complete();
      await pumpEventQueue();
      gates[1].complete();
      await Future.wait([first, second, third]);
      expect(runs, [ScheduleScope.persistentOnly, ScheduleScope.full]);
    });

    test('the last request wins: its run starts after it was made', () async {
      final values = <int>[];
      var setting = 0;
      final s = NotificationScheduler((_) async {
        values.add(setting);
        await Future<void>.delayed(Duration.zero);
      });
      final a = s.request();
      setting = 1;
      final b = s.request();
      setting = 2;
      final c = s.request();
      await Future.wait([a, b, c]);
      expect(values, [0, 2]);
    });

    test('a failing run does not block the next request', () async {
      var calls = 0;
      final s = NotificationScheduler((_) async {
        calls++;
        if (calls == 1) throw StateError('boom');
      });
      await s.request();
      await s.request();
      expect(calls, 2);
      expect(s.isRunning, isFalse);
    });

    test('ScheduleScope.merge', () {
      expect(
        ScheduleScope.persistentOnly.merge(ScheduleScope.full),
        ScheduleScope.full,
      );
      expect(
        ScheduleScope.full.merge(ScheduleScope.persistentOnly),
        ScheduleScope.full,
      );
    });
  });
}
