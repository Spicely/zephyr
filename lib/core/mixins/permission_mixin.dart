import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../generated/l10n.dart';
import '../exceptions.dart';
import '../zephyr.dart';

mixin PermissionMixin {
  static const _bannerTag = 'permission_banner';

  bool _ok(PermissionStatus s) => s.isGranted || s.isLimited;

  Future<void> _ensure(Permission p, PermissionType type, String msg) async {
    if (kIsWeb) return;
    if (!_ok(await p.request())) throw PermissionException(type, msg);
  }

  Future<void> requestLocationPermission() => _ensure(Permission.location, PermissionType.location, S.current.locationPermFailed);
  Future<void> requestCameraPermission() => _ensure(Permission.camera, PermissionType.camera, S.current.cameraPermFailed);
  Future<void> requestMicrophonePermission() => _ensure(Permission.microphone, PermissionType.microphone, S.current.micPermFailed);

  Future<void> requestStoragePermission() async {
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!isIos && !isAndroid) return;
    final s = S.current;
    final title = s.storagePermTitle;
    final desc = s.storagePermDesc(zephyr.config.appName);

    if (isIos) {
      if (_ok(await Permission.photos.status)) return;
      if (await _withBanner(title, desc, () async => _ok(await Permission.photos.request()))) return;
      throw PermissionException(PermissionType.storage, s.storagePermFailed);
    }

    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    if (sdkInt >= 33) {
      if (_ok(await Permission.photos.status) && _ok(await Permission.videos.status)) return;
      final ok = await _withBanner(title, desc, () async => _ok(await Permission.photos.request()) && _ok(await Permission.videos.request()));
      if (ok) return;
    } else {
      if (await Permission.storage.isGranted) return;
      if (await _withBanner(title, desc, () async => (await Permission.storage.request()).isGranted)) return;
    }
    throw PermissionException(PermissionType.storage, s.storagePermFailed);
  }

  Future<void> requestInstallPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || await Permission.requestInstallPackages.isGranted) return;
    final s = S.current;
    final ok = await _withBanner(
      s.installPermTitle,
      s.installPermDesc(zephyr.config.appName),
      () async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return (await Permission.requestInstallPackages.request()).isGranted;
      },
    );
    if (!ok) throw PermissionException(PermissionType.installPackages, s.installPermFailed);
  }

  Future<bool> _withBanner(String title, String message, Future<bool> Function() action) async {
    SmartDialog.show(
      tag: _bannerTag,
      alignment: Alignment.topCenter,
      maskColor: Colors.transparent,
      clickMaskDismiss: false,
      usePenetrate: true,
      backType: SmartBackType.ignore,
      builder: (_) => SafeArea(
        bottom: false,
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(15.w, 12.h, 15.w, 0),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8.r),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: const Color(0xFF191919), fontWeight: FontWeight.bold, fontSize: 18.sp)),
              4.verticalSpace,
              Text(message, style: TextStyle(color: const Color(0xFF818181), fontSize: 13.sp)),
            ],
          ),
        ),
      ),
    );
    try {
      return await action();
    } finally {
      await SmartDialog.dismiss(tag: _bannerTag);
    }
  }
}
