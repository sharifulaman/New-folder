import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app.dart';
import '../../app/tokens.dart';
import '../../backup/backup.dart';
import '../../backup/drive_backup.dart';
import '../../core/money.dart';
import '../../core/report_math.dart';
import '../../data/providers.dart';
import '../../platform/file_output.dart';
import '../../platform/phone_schedule.dart';
import '../../widgets/widgets.dart';

/// Save a locked backup, or open one on a new phone.
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  final _pass = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pass.dispose();
    _again.dispose();
    super.dispose();
  }

  void _say(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(m)));

  Future<void> _save({required bool share}) async {
    if (_pass.text.length < 8) return _say('Use at least 8 letters or numbers for the password.');
    if (_pass.text != _again.text) return _say('The two passwords are not the same.');
    setState(() => _busy = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = await exportAll(ref.read(databaseProvider), prefs);
      final bytes = await lockBackup(data, _pass.text);
      final d = DateTime.now();
      final name = 'Takzo-backup-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.takzo';
      final out = ref.read(fileOutputProvider);
      if (share) {
        await out.share(name, bytes, mime: 'application/octet-stream');
      } else {
        _say('Saved to ${await out.save(name, bytes, mime: 'application/octet-stream')}');
      }
      _pass.clear();
      _again.clear();
    } catch (_) {
      _say('The backup could not be made. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final bytes = await ref.read(fileOutputProvider).pick();
    if (bytes == null || !mounted) return;
    final password = await _askPassword();
    if (password == null || !mounted) return;
    await _doRestore(bytes, password);
  }

  Future<void> _doRestore(List<int> bytes, String password) async {
    setState(() => _busy = true);
    try {
      final data = await unlockBackup(bytes, password);
      final entries = (data['entries'] as List).length;
      if (!mounted) return;
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const AppText.section('Replace everything on this phone?'),
          content: AppText.body(
              'The backup has $entries entries. Everything on this phone now (except cards) is replaced. You cannot undo this.',
              maxLines: 5),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace')),
          ],
        ),
      );
      if (yes != true) return;
      await importAll(ref.read(databaseProvider), await SharedPreferences.getInstance(), data);
      ref.invalidate(settingsStateProvider);
      repaintWholeApp();
      final all = await ref.read(entryRepositoryProvider).watchAll().first;
      final month = buildReport(all, ReportPeriod.month, DateTime.now()).total;
      _say('Backup opened. $entries entries. This month: ${formatTk(month)}.');
    } on WrongPasswordException {
      _say('Wrong password, or this is not a Takzo backup.');
    } catch (_) {
      _say('This backup could not be opened.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // --- Google Drive ---

  Future<void> _uploadToDrive() async {
    final password = await _askNewPassword(title: 'Password for Drive backup');
    if (password == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final drive = ref.read(driveBackupProvider);
      await drive.upload(password);
      _say('Backup saved to Google Drive.');
    } on DriveBackupException catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Could not save to Google Drive.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFromDrive() async {
    setState(() => _busy = true);
    List<DriveBackupFile> files;
    try {
      files = await ref.read(driveBackupProvider).list();
    } on DriveBackupException catch (e) {
      _say(e.message);
      if (mounted) setState(() => _busy = false);
      return;
    } catch (_) {
      _say('Could not list Drive backups.');
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (mounted) setState(() => _busy = false);

    if (files.isEmpty) return _say('No backups on Google Drive.');
    if (!mounted) return;

    final chosen = await showDialog<DriveBackupFile>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const AppText.section('Choose a backup'),
        children: [
          for (final f in files)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, f),
              child: Text('${f.name}  —  ${f.date.toLocal().toString().substring(0, 16)}'),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;

    final password = await _askPassword();
    if (password == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final bytes = await ref.read(driveBackupProvider).download(chosen.id);
      await _doRestore(bytes, password);
    } on DriveBackupException catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Could not download from Drive.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setupAutoBackup() async {
    final password = await _askNewPassword(title: 'Password for daily auto-backup');
    if (password == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('driveBackupPassword', password);
    await ref.read(settingsProvider).setDriveBackupOn(true);
    await ref.read(phoneScheduleProvider).setDriveBackup(true);
    _say('Daily auto-backup to Google Drive is on.');
    setState(() {});
  }

  Future<void> _disableAutoBackup() async {
    await ref.read(settingsProvider).setDriveBackupOn(false);
    await ref.read(phoneScheduleProvider).setDriveBackup(false);
    _say('Daily auto-backup turned off.');
    setState(() {});
  }

  Future<String?> _askNewPassword({required String title}) {
    final c = TextEditingController();
    final c2 = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: AppText.section(title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: c, obscureText: true, autofocus: true, decoration: const InputDecoration(hintText: 'Password (8+ characters)')),
          const SizedBox(height: 8),
          TextField(controller: c2, obscureText: true, decoration: const InputDecoration(hintText: 'Password again')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (c.text.length < 8) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('At least 8 characters')));
                return;
              }
              if (c.text != c2.text) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
                return;
              }
              Navigator.pop(ctx, c.text);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<String?> _askPassword() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AppText.section('Backup password'),
        content: TextField(controller: c, obscureText: true, autofocus: true, decoration: const InputDecoration(hintText: 'Password')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Open')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final driveOn = ref.read(settingsProvider).driveBackupOn;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Locked backup', bangla: 'লক করা ব্যাকআপ'),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              // --- Google Drive ---
              const SectionTitle('Google Drive', bangla: 'গুগল ড্রাইভ'),
              const HintLine('Save an encrypted backup to your Google Drive, or restore one.'),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 0),
                child: Row(children: [
                  Expanded(child: PrimaryButton(label: 'Save to Drive', section: Section.settings, onPressed: _busy ? null : _uploadToDrive)),
                  const SizedBox(width: 12),
                  Expanded(child: PrimaryButton(label: 'Restore', secondary: true, onPressed: _busy ? null : _restoreFromDrive)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
                child: Row(children: [
                  Expanded(
                    child: driveOn
                        ? PrimaryButton(label: 'Auto-backup: ON', secondary: true, onPressed: _busy ? null : _disableAutoBackup)
                        : PrimaryButton(label: 'Turn on daily auto-backup', secondary: true, onPressed: _busy ? null : _setupAutoBackup),
                  ),
                ]),
              ),

              // --- Local backup ---
              const SectionTitle('Local backup', bangla: 'ফোনে ব্যাকআপ'),
              const HintLine('A copy of all your entries, accounts and goals, locked with a password. Use it to move to a new phone.'),
              LabeledField(label: 'Password', controller: _pass, obscure: true),
              LabeledField(label: 'Password again', controller: _again, obscure: true),
              const YellowNote(
                  bold: 'Keep this password safe.',
                  text: 'Takzo does not keep it. If you forget it, nobody can open the backup. Card numbers are not in the backup.'),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 0),
                child: Row(children: [
                  Expanded(child: PrimaryButton(label: 'Save', section: Section.settings, onPressed: _busy ? null : () => _save(share: false))),
                  const SizedBox(width: 12),
                  Expanded(child: PrimaryButton(label: 'Share', secondary: true, onPressed: _busy ? null : () => _save(share: true))),
                ]),
              ),
              const SectionTitle('Open a backup', bangla: 'ব্যাকআপ খুলুন'),
              const HintLine('On a new phone: pick the backup file, type its password. Everything here is replaced.'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
                child: PrimaryButton(label: 'Open a backup file', secondary: true, onPressed: _busy ? null : _restore),
              ),
              if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            ]),
          ),
        ]),
      ),
    );
  }
}
