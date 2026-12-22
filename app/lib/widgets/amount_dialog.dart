import 'package:flutter/material.dart';

import '../core/money.dart';
import 'app_text.dart';

/// Asks for a money amount in taka. Returns paisa, or null if cancelled.
Future<int?> askAmount(BuildContext context, {required String title, required int initial}) {
  final controller = TextEditingController(text: initial == 0 ? '' : (initial ~/ 100).toString());
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: AppText.section(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(prefixText: 'Tk '),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            final v = parsePaisa(controller.text);
            Navigator.pop(ctx, v > 0 ? v : null);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
