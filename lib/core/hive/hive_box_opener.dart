import 'package:hive/hive.dart';

import '../api/app_exception.dart';
import '../log/app_log.dart';

/// Opens Hive boxes with the corruption policy of
/// docs/04_DATABASE_SCHEMA.md §5 (DEF-18).
///
/// Hive 2 also reports a failed open as an uncaught zone error; the global
/// handlers installed by `bootstrap()` log it.
abstract final class HiveBoxOpener {
  static const String _logName = 'Hive';

  /// Opens a disposable cache box. An unreadable box is deleted from disk
  /// and reopened empty: losing cached content is acceptable.
  static Future<Box<T>> cache<T>(String name) =>
      _recreateOnFailure(name, () => Hive.openBox<T>(name));

  /// Lazy variant of [cache].
  static Future<LazyBox<T>> lazyCache<T>(String name) =>
      _recreateOnFailure(name, () => Hive.openLazyBox<T>(name));

  /// Opens a box holding user data. It is never deleted: one reopen with
  /// crash recovery is attempted, then `HIVE_BOX_UNREADABLE` is thrown.
  static Future<Box<T>> userData<T>(String name) async {
    try {
      return await Hive.openBox<T>(name);
    } catch (e) {
      _logCorrupt(name, e);
    }
    try {
      return await Hive.openBox<T>(name, crashRecovery: true);
    } catch (e) {
      throw StorageException(
        AppErrorCode.hiveBoxUnreadable,
        params: {'box': name},
        cause: e,
      );
    }
  }

  static Future<B> _recreateOnFailure<B>(
    String name,
    Future<B> Function() open,
  ) async {
    try {
      return await open();
    } catch (e) {
      _logCorrupt(name, e);
    }
    try {
      // A failed open already released the `.lock` file, so deleting it may
      // throw after the `.hive` file itself is gone: reopening decides.
      await Hive.deleteBoxFromDisk(name);
    } catch (e) {
      AppLog.w('Partial delete of box "$name"', name: _logName, error: e);
    }
    try {
      return await open();
    } catch (e) {
      throw StorageException(
        AppErrorCode.hiveBoxUnreadable,
        params: {'box': name},
        cause: e,
      );
    }
  }

  static void _logCorrupt(String name, Object error) => AppLog.w(
    'Box "$name" unreadable',
    name: _logName,
    code: AppErrorCode.cacheCorrupt,
    error: error,
  );
}
