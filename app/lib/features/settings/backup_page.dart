import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app.dart';
import '../../app/tokens.dart';
import '../../backup/backup.dart';
import '../../core/money.dart';
import '../../core/report_math.dart';
import '../../data/providers.dart';
import '../../platform/file_output.dart';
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
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Locked backup', bangla: 'লক করা ব্যাকআপ'),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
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
