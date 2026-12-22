import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';

/// Keeps SMS flowing while the app is open: new SMS now, missed SMS when the app comes back.
class SmsWatcher extends ConsumerStatefulWidget {
  const SmsWatcher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<SmsWatcher> createState() => _SmsWatcherState();
}

class _SmsWatcherState extends ConsumerState<SmsWatcher> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(smsPlatformProvider).onArrived(() async {
      await ref.read(smsSyncProvider).drainQueue();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The background worker may have saved messages while we were away.
    final db = ref.read(databaseProvider);
    ref.read(smsSyncProvider).syncMissed().whenComplete(
        () => db.markTablesUpdated({db.entries, db.accounts}));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
