# Takzo (ট্যাকজো)

Spec: `../takzo-requirements.md`. Design pictures and data: `../pack/takzo-build-pack/`.

## Where things are

```text
lib/
├── main.dart          starts the app (opens the encrypted database)
├── app/               router.dart (all screens + addresses), theme.dart, tokens.dart (colours, sizes)
├── core/              money.dart, money_rules.dart (section 9), dates.dart (Dhaka time), categories.dart
├── data/              tables.dart, database.dart, *_repository.dart, providers.dart (Riverpod), settings.dart
├── widgets/           EVERY shared widget lives here. Import: widgets/widgets.dart
└── features/          one folder per area. Pages only put widgets together.
    ├── start/ today/ add/ entries/ check/ reports/ accounts/ goals/ settings/ voice/ vault/ pdf/
├── sms/               sms_parser.dart (port of sms_parser.js), sms_gate.dart (bank or not),
│                      sms_processor.dart (SMS -> entry), sms_sync.dart, sms_platform.dart, sms_worker.dart
├── voice/             number_words.dart (আশি -> 80), voice_parser.dart (split + parse), speech_input.dart
├── vault/             vault_lock.dart (30 s + background), platform_guards.dart (fingerprint, FLAG_SECURE, clipboard), card_secrets.dart
├── pdf/               pdf_export.dart (pages -> images -> PDF, share, save)
android/.../kotlin/    SmsReceiver (drops OTP + non-bank), SmsQueue, SmsWorker (background), SmsBridge, MainActivity, ScreenGuard (FLAG_SECURE, safe clipboard), FileSaver (PDF to Downloads)
```

## How an SMS gets in

```text
SMS arrives -> SmsReceiver: OTP? drop. Not a bank? drop. -> queue file
  app open   -> Dart drains the queue now
  app closed -> WorkManager starts a background engine -> smsWorkerMain -> SmsProcessor
SmsProcessor: bank? -> OTP? -> seen before? -> parse -> same payment twice? -> remembered answer? -> save
```
Messages it cannot read go to Please check (entry with amount 0). They are never dropped silently.

Rules for adding code
- A screen file only calls widgets from `widgets/`. If you build the same thing twice, move it to `widgets/`.
- Text always uses `AppText`. Colours and sizes only come from `app/tokens.dart` and `context.colors`.
- Screens read data with `ref.watch(...)` from `data/providers.dart`. No SQL in screens.
- Money is whole paisa (int). Never double.

## Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after changing data/tables.dart
flutter test
flutter run                                                # phone with USB debugging
```
