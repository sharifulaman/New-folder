import 'package:flutter/material.dart';

/// Shows a message with an Undo button. Pass a messenger taken BEFORE closing the page.
void showUndoSnack(ScaffoldMessengerState messenger, String message, VoidCallback onUndo) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 6),
    action: SnackBarAction(label: 'Undo', onPressed: onUndo),
  ));
}
