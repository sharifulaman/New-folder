import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/tokens.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../ocr/ocr_scanner.dart';
import '../../ocr/receipt_parser.dart';
import '../../widgets/widgets.dart';

/// Scan a receipt with the camera or gallery, extract items, and save as entries.
class ScanReceiptPage extends ConsumerStatefulWidget {
  const ScanReceiptPage({super.key});

  @override
  ConsumerState<ScanReceiptPage> createState() => _ScanReceiptPageState();
}

class _ScanReceiptPageState extends ConsumerState<ScanReceiptPage> {
  File? _image;
  ReceiptResult? _result;
  bool _scanning = false;
  String? _error;
  final _scanner = OcrScanner();
  final _selected = <int>{};

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
    if (xfile == null) return;
    final file = File(xfile.path);
    setState(() { _image = file; _scanning = true; _error = null; _result = null; });

    try {
      final bangla = ref.read(settingsStateProvider).bangla;
      final text = await _scanner.scan(file, bangla: bangla);
      if (text.trim().isEmpty) {
        setState(() { _scanning = false; _error = 'Could not read any text from this image. Try a clearer photo.'; });
        return;
      }
      final result = parseReceipt(text);
      setState(() {
        _scanning = false;
        _result = result;
        _selected.addAll(List.generate(result.items.length, (i) => i));
        if (result.items.isEmpty) _error = 'Found text but no amounts. Try a receipt with prices.';
      });
    } catch (e) {
      setState(() { _scanning = false; _error = 'Could not scan: $e'; });
    }
  }

  Future<void> _save() async {
    final result = _result;
    if (result == null) return;
    final repo = ref.read(entryRepositoryProvider);
    final at = result.date ?? DateTime.now();
    var count = 0;
    for (final i in _selected) {
      final item = result.items[i];
      await repo.add(
        kind: EntryKind.expense,
        amount: item.amountPaisa,
        accountId: ref.read(settingsProvider).lastAccountId ?? 1,
        category: item.category.name,
        title: result.shopName != null ? '${item.name} (${result.shopName})' : item.name,
        at: at,
        source: EntrySource.typed,
      );
      count++;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text('Saved $count items from receipt')),
    );
    context.canPop() ? context.pop() : context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final bangla = ref.watch(settingsStateProvider).bangla;
    final items = _result?.items ?? [];

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Scan receipt', bangla: 'রসিদ স্ক্যান'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 16), children: [
              if (_image == null) ...[
                const SizedBox(height: 40),
                Icon(Icons.document_scanner_outlined, size: 80, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Center(child: AppText.body('Take a photo of a receipt or pick one from your gallery.', maxLines: 3)),
                const SizedBox(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _ActionButton(icon: Icons.camera_alt_outlined, label: 'Camera', onTap: () => _pick(ImageSource.camera)),
                  const SizedBox(width: 24),
                  _ActionButton(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: () => _pick(ImageSource.gallery)),
                ]),
              ],
              if (_image != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  child: Image.file(_image!, height: 200, width: double.infinity, fit: BoxFit.cover),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: AppText.small(_scanning ? 'Reading…' : '${items.length} items found')),
                  TextButton.icon(
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Retake'),
                    onPressed: () => setState(() { _image = null; _result = null; _error = null; _selected.clear(); }),
                  ),
                ]),
              ],
              if (_scanning)
                const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator())),
              if (_error != null)
                Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: AppText.body(_error!, maxLines: 3)),
              if (_result?.shopName != null) ...[
                const SizedBox(height: 8),
                AppText.section(_result!.shopName!),
              ],
              if (_result?.totalPaisa != null) ...[
                const SizedBox(height: 4),
                AppText.small('Total: ${formatTk(_result!.totalPaisa!, bangla: bangla)}'),
              ],
              if (items.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (var i = 0; i < items.length; i++)
                  CheckboxListTile(
                    value: _selected.contains(i),
                    onChanged: (v) => setState(() => v == true ? _selected.add(i) : _selected.remove(i)),
                    title: AppText.name(items[i].name),
                    subtitle: AppText.small('${items[i].category.en} · ${formatTk(items[i].amountPaisa, bangla: bangla)}'),
                    secondary: Icon(items[i].category.icon, color: items[i].category.solid),
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                  ),
              ],
            ]),
          ),
          if (items.isNotEmpty && _selected.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(kPagePadding),
              child: PrimaryButton(
                label: 'Save ${_selected.length} ${_selected.length == 1 ? "item" : "items"}',
                onPressed: _save,
              ),
            ),
        ]),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(color: c.primaryContainer, borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, size: 32, color: c.onPrimaryContainer),
        ),
        const SizedBox(height: 8),
        AppText.small(label),
      ]),
    );
  }
}
