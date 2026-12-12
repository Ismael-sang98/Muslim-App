import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_update_repository.dart';
import '../domain/app_release.dart';

export '../data/app_update_repository.dart' show installedVersionProvider;

/// A newer release than the installed one, or `null`. Not auto-disposed:
/// GitHub is queried once per process (docs/07 slice 6).
final availableUpdateProvider = FutureProvider<AppRelease?>((ref) async {
  final release = await ref.watch(appUpdateRepositoryProvider).latestRelease();
  if (release == null) return null;
  final current = await ref.watch(installedVersionProvider.future);
  return isNewerVersion(release.tag, current) ? release : null;
});

/// Whether the update dialog was already offered in this process.
class UpdatePrompted extends Notifier<bool> {
  @override
  bool build() => false;

  /// `true` the first time only.
  bool claim() {
    if (state) return false;
    state = true;
    return true;
  }
}

final updatePromptedProvider = NotifierProvider<UpdatePrompted, bool>(
  UpdatePrompted.new,
);
