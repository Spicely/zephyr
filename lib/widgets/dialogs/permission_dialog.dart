import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoAlertDialog, CupertinoDialogAction;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/exceptions.dart';
import '../../generated/l10n.dart';

class PermissionDialog extends StatelessWidget {
  final PermissionException exception;

  const PermissionDialog({super.key, required this.exception});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return CupertinoAlertDialog(
      title: Text(exception.message),
      content: SizedBox(height: 60, child: Center(child: Text(s.openAppSettingsPrompt))),
      actions: [
        CupertinoDialogAction(
          onPressed: SmartDialog.dismiss,
          child: Text(s.cancel, style: const TextStyle(color: Colors.black)),
        ),
        CupertinoDialogAction(
          onPressed: () {
            SmartDialog.dismiss();
            openAppSettings();
          },
          child: Text(s.confirm, style: const TextStyle(color: Colors.blue)),
        ),
      ],
    );
  }
}
