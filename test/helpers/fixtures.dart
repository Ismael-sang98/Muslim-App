import 'dart:convert';
import 'dart:io';

/// Reads `test/fixtures/<name>` as decoded JSON.
Object? loadJsonFixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync());

/// Reads `test/fixtures/<name>` as a JSON object.
Map<String, dynamic> loadJsonObjectFixture(String name) =>
    loadJsonFixture(name)! as Map<String, dynamic>;
