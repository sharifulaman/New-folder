import 'package:flutter/services.dart';

import 'sms_processor.dart';

/// The Kotlin side of SMS: permission, the queue the receiver fills, and the inbox.
class SmsPlatform {
  SmsPlatform();
  static const _channel = MethodChannel('takzo/sms');

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // not Android (tests, desktop)
    } on PlatformException {
      return null;
    }
  }

  Future<bool> hasPermission() async => await _call<bool>('hasPermission') ?? false;

  Future<bool> requestPermission() async => await _call<bool>('requestPermission') ?? false;

  /// Tells Kotlin which senders count as banks, so it drops other SMS before saving anything.
  Future<void> setGateTokens(List<String> tokens) => _call<void>('setGateTokens', tokens);

  /// Messages the receiver saved while the app was closed. Call [ack] after handling them.
  Future<List<RawSms>> takeQueue() async => _toRaw(await _call<List<Object?>>('takeQueue'));

  Future<void> ack(Iterable<String> ids) => _call<void>('ack', ids.toList());

  /// Bank messages from the phone inbox since [sinceMillis]. Kotlin only returns bank ones.
  Future<List<RawSms>> readInbox(int sinceMillis) async =>
      _toRaw(await _call<List<Object?>>('readInbox', sinceMillis));

  /// Called when a bank SMS arrives while the app is open.
  void onArrived(Future<void> Function() handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'smsArrived') await handler();
      return null;
    });
  }

  List<RawSms> _toRaw(List<Object?>? list) => [
        for (final e in list ?? const [])
          RawSms(
            sender: (e as Map)['sender'] as String,
            body: e['body'] as String,
            at: DateTime.fromMillisecondsSinceEpoch(e['at'] as int, isUtc: true),
            id: e['id'] as String?,
          ),
      ];
}
