import 'package:flutter/material.dart';

import '../l10n/locale_service.dart';

/// Asks before something that matters, such as deleting or signing out.
/// True only when the user picks [confirmLabel]; tapping outside means no.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  Color? confirmColor,
  bool dark = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: dark ? Colors.grey.shade900 : null,
      title: Text(
        title,
        style: dark ? const TextStyle(color: Colors.white) : null,
      ),
      content: Text(
        message,
        style: dark ? const TextStyle(color: Colors.white70) : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel ?? tr('cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel, style: TextStyle(color: confirmColor)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// [showConfirmDialog] for deleting a record on the black admin screens.
Future<bool> confirmDelete(BuildContext context) => showConfirmDialog(
  context,
  title: tr('delete'),
  message: tr('cannotBeUndone'),
  confirmLabel: tr('delete'),
  confirmColor: Colors.red,
  dark: true,
);
