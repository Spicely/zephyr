import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/exceptions.dart';

class PermissionDialog extends StatelessWidget {
  final PermissionException exception;

  const PermissionDialog({super.key, required this.exception});

  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
    title: Text(exception.message),
    content: const SizedBox(height: 60, child: Center(child: Text('是否打开应用设置'))),
    actions: [
      CupertinoDialogAction(
        onPressed: SmartDialog.dismiss,
        child: const Text('取消', style: TextStyle(color: Colors.black)),
      ),
      CupertinoDialogAction(
        onPressed: () {
          SmartDialog.dismiss();
          openAppSettings();
        },
        child: const Text('确认', style: TextStyle(color: Colors.blue)),
      ),
    ],
  );
}
