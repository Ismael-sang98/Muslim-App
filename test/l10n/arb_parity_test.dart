import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _languages = ['tr', 'en', 'fr'];

Map<String, dynamic> _readArb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

/// Message keys (metadata entries `@key` and `@@locale` excluded).
Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

/// Top-level ICU placeholders of [message] (`{name}` or `{count, plural, …}`);
/// text nested inside plural/select branches is ignored.
Set<String> placeholdersOf(String message) {
  final result = <String>{};
  var depth = 0;
  for (var i = 0; i < message.length; i++) {
    final char = message[i];
    if (char == '{') {
      if (depth == 0) {
        final match = RegExp(r'[A-Za-z_]\w*').matchAsPrefix(message, i + 1);
        if (match != null) result.add(match.group(0)!);
      }
      depth++;
    } else if (char == '}') {
      depth--;
    }
  }
  return result;
}

void main() {
  final arbs = {for (final lang in _languages) lang: _readArb(lang)};
  final templateKeys = _messageKeys(arbs['tr']!);

  test('placeholdersOf ignores text inside plural branches', () {
    expect(
      placeholdersOf('{count, plural, =1{one {x}} other{{count} days}} {name}'),
      {'count', 'name'},
    );
  });

  for (final lang in _languages.skip(1)) {
    test('app_$lang.arb has exactly the keys of app_tr.arb', () {
      final keys = _messageKeys(arbs[lang]!);
      expect(templateKeys.difference(keys), isEmpty, reason: 'missing');
      expect(keys.difference(templateKeys), isEmpty, reason: 'extra');
    });

    test('app_$lang.arb uses the same placeholders as app_tr.arb', () {
      final mismatches = <String>[];
      for (final key in templateKeys) {
        final expected = placeholdersOf(arbs['tr']![key] as String);
        final actual = placeholdersOf(arbs[lang]![key] as String? ?? '');
        if (!_sameSet(expected, actual)) {
          mismatches.add('$key: tr=$expected $lang=$actual');
        }
      }
      expect(mismatches, isEmpty);
    });
  }
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
