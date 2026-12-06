import 'package:flutter/material.dart';

mixin FocusMixin {
  BuildContext? context;

  void unfocus() {
    final ctx = context;
    if (ctx != null) {
      FocusScope.of(ctx).unfocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }
}
