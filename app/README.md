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
├── backup/            backup.dart (locked backup: PBKDF2 + AES-256-GCM; card numbers are never in it)
├── platform/          file_output.dart, phone_schedule.dart, app_icon_switcher.dart, summary_worker.dart (10 PM)
├── update/            update_config.dart (version.json address), update_service.dart (big updates), patch_service.dart (Shorebird)
├── email/             email_config.dart (Google client id), gmail_reader.dart (read-only, bank emails only)
core/words.dart + core/bangla_words.dart   Bangla everywhere: AppText shows the Bangla for any English text in the list
tool/                  render_icons_test.dart (icon PNGs), make_icon_aliases.py (56 launcher icons), split_loading_svg.py
android/.../kotlin/    SmsReceiver (drops OTP + non-bank), SmsQueue, SmsWorker (background), SmsBridge, MainActivity,
                       ScreenGuard (FLAG_SECURE, safe clipboard), FileSaver, AppIcon, Notifier, BackgroundDart,
                       SummaryWorker (10 PM), UpdateWorker (daily check), Installer (checks package + signing key, installs)
```

## One-time setups (only the owner can do these)

### 1. Release key (needed for big updates)
Android only installs an update made with the same key. Make it once and keep two copies (USB stick + safe cloud folder). Lose it and the app can never be updated again.
```bash
keytool -genkey -v -keystore takzo-release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias takzo
```
Make `android/key.properties` (it is in .gitignore; never commit it, never commit the .jks):
```text
storeFile=C:/keys/takzo-release.jks
storePassword=<your password>
keyAlias=takzo
keyPassword=<your password>
```

### 2. Shorebird (small fixes without installing)
```bash
# install: https://docs.shorebird.dev
shorebird login
shorebird init                 # in this app folder, once
shorebird release android      # every big version
shorebird patch android        # a small fix: colour, text, Dart code
```

### 3. Big updates (new APK)
1. Raise `version:` in pubspec.yaml (for example `1.2.0+12`). Build with `shorebird release android --artifact apk`.
2. Get the SHA-256: `certutil -hashfile app-release.apk SHA256` (Windows).
3. Make a GitHub Release with the APK and a `version.json`:
```json
{ "version": "1.2.0", "build": 12, "sizeMb": 18, "sha256": "<64 letters>",
  "url": "https://github.com/<you>/<repo>/releases/download/v1.2.0/takzo-1.2.0.apk",
  "news": { "en": ["Full black mode"], "bn": ["পুরো কালো মোড"] } }
```
The app reads `kUpdateManifestUrl` in `lib/update/update_config.dart`. The repo must be public for this to work.

### 4. Gmail (Read bank email)
Google Cloud Console -> new project -> enable Gmail API -> OAuth consent screen (scope `gmail.readonly`, add yourself as test user)
-> make an **Android** client (package `com.shabbirashab.takzo` + the SHA-1 of your release key) and a **Web** client.
Put the Web client id in `kGoogleWebClientId` in `lib/email/email_config.dart`.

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
