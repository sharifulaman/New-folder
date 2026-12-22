import '../data/banks.dart';
import '../data/database.dart';
import '../data/settings.dart';
import 'sms_gate.dart';
import 'sms_platform.dart';
import 'sms_processor.dart';

/// Moves SMS from Android into the database. One run at a time.
class SmsSync {
  SmsSync(this._db, this._platform, this._settings, this._loadBanks);
  final AppDatabase _db;
  final SmsPlatform _platform;
  final AppSettings _settings;
  final Future<List<Bank>> Function() _loadBanks;

  Future<void> _chain = Future.value();

  Future<T> _one<T>(Future<T> Function() job) {
    final run = _chain.then((_) => job());
    _chain = run.then((_) => null, onError: (_) => null);
    return run;
  }

  /// SMS saved by the receiver while the app was closed.
  Future<SmsBatchResult> drainQueue() => _one(() async {
        final items = await _platform.takeQueue();
        if (items.isEmpty) return SmsBatchResult();
        final result = await SmsProcessor(_db, await _loadBanks()).processAll(items);
        await _platform.ack([for (final i in items) if (i.id != null) i.id!]);
        return result;
      });

  /// First time (Allow SMS page): read the last [days] days.
  Future<SmsBatchResult> importDays(int days) => _one(() async {
        final banks = await _loadBanks();
        await _platform.setGateTokens(gateTokens(banks));
        final since = DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;
        final items = await _platform.readInbox(since);
        final result = await SmsProcessor(_db, banks).processAll(items);
        await _settings.setLastSmsReadAt(DateTime.now().millisecondsSinceEpoch);
        return result;
      });

  /// "Only new messages": start reading from now, skip the old ones.
  Future<void> startFromNow() => _one(() async {
        await _platform.setGateTokens(gateTokens(await _loadBanks()));
        await _settings.setLastSmsReadAt(DateTime.now().millisecondsSinceEpoch);
      });

  /// Turned off in Settings: the receiver stops keeping anything.
  Future<void> stop() => _one(() => _platform.setGateTokens(const []));

  /// App start or resume: queue first, then anything that arrived while we were not running.
  Future<SmsBatchResult> syncMissed() async {
    if (!_settings.smsOn || !await _platform.hasPermission()) return SmsBatchResult();
    final total = SmsBatchResult();
    final banks = await _loadBanks();
    await _platform.setGateTokens(gateTokens(banks));
    total.add(await drainQueue());
    total.add(await _one(() async {
      final from = _settings.lastSmsReadAt;
      if (from == 0) return SmsBatchResult();
      final started = DateTime.now().millisecondsSinceEpoch;
      final items = await _platform.readInbox(from - const Duration(minutes: 10).inMilliseconds);
      final result = await SmsProcessor(_db, banks).processAll(items);
      await _settings.setLastSmsReadAt(started);
      return result;
    }));
    return total;
  }
}
