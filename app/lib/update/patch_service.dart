import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Small updates (Shorebird patches): Dart code, screens, colours, text. They download by themselves
/// at app start and are used from the next start. Nothing to install.
enum PatchState { notSetUp, upToDate, downloading, restartToFinish }

class PatchService {
  final _updater = ShorebirdUpdater();

  /// False in debug builds and before `shorebird release android` was used.
  bool get available => _updater.isAvailable;

  Future<int?> currentPatch() async {
    if (!available) return null;
    try {
      return (await _updater.readCurrentPatch())?.number;
    } catch (_) {
      return null;
    }
  }

  Future<PatchState> state() async {
    if (!available) return PatchState.notSetUp;
    try {
      return switch (await _updater.checkForUpdate()) {
        UpdateStatus.upToDate => PatchState.upToDate,
        UpdateStatus.outdated => PatchState.downloading,
        UpdateStatus.restartRequired => PatchState.restartToFinish,
        UpdateStatus.unavailable => PatchState.notSetUp,
      };
    } catch (_) {
      return PatchState.upToDate;
    }
  }

  /// Downloads a waiting patch now (it is used from the next start).
  Future<void> fetch() async {
    if (available) await _updater.update();
  }
}

final patchServiceProvider = Provider((ref) => PatchService());
