import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoAlertDialog, CupertinoDialogAction;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/l10n.dart';

class ConfirmDialog extends StatelessWidget {
  final String title;
  final String content;
  final String? cancelText;
  final String? confirmText;
  final bool isDanger;
  final VoidCallback onConfirm;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    this.cancelText,
    this.confirmText,
    this.isDanger = true,
    required this.onConfirm,
  });

  static Future<void> show({
    required String title,
    required String content,
    String? cancelText,
    String? confirmText,
    bool isDanger = true,
    required VoidCallback onConfirm,
  }) => SmartDialog.show(
    tag: 'confirm_dialog',
    builder: (_) => ConfirmDialog(
      title: title,
      content: content,
      cancelText: cancelText,
      confirmText: confirmText,
      isDanger: isDanger,
      onConfirm: onConfirm,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = S.of(context);
    return CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(content),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => SmartDialog.dismiss(tag: 'confirm_dialog'),
          child: Text(cancelText ?? s.cancel, style: TextStyle(color: scheme.onSurface)),
        ),
        CupertinoDialogAction(
          onPressed: () {
            SmartDialog.dismiss(tag: 'confirm_dialog');
            onConfirm();
          },
          child: Text(
            confirmText ?? s.confirm,
            style: TextStyle(color: isDanger ? scheme.error : scheme.primary),
          ),
        ),
      ],
    );
  }
}
