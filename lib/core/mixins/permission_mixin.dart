import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:permission_handler/permission_handler.dart';

import '../exceptions.dart';
import '../zephyr.dart';

mixin PermissionMixin {
  static const _bannerTag = 'permission_banner';

  bool _ok(PermissionStatus s) => s.isGranted || s.isLimited;

  Future<void> _ensure(Permission p, PermissionType type, String msg) async {
    if (!_ok(await p.request())) throw PermissionException(type, msg);
  }

  Future<void> requestLocationPermission() => _ensure(Permission.location, PermissionType.location, '定位权限获取失败');
  Future<void> requestCameraPermission() => _ensure(Permission.camera, PermissionType.camera, '相机权限获取失败');
  Future<void> requestMicrophonePermission() => _ensure(Permission.microphone, PermissionType.microphone, '麦克风权限获取失败');

  Future<void> requestStoragePermission() async {
    if (kIsWeb || (!Platform.isIOS && !Platform.isAndroid)) return;
    const title = '相册权限使用说明';
    final desc = '${zephyr.config.appName}正在向您获取"存储权限"，同意后，用于为您提供图片保存/视频保存/文件下载功能';

    if (Platform.isIOS) {
      if (_ok(await Permission.photos.status)) return;
      if (await _withBanner(title, desc, () async => _ok(await Permission.photos.request()))) return;
      throw const PermissionException(PermissionType.storage, '存储权限获取失败');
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
    throw const PermissionException(PermissionType.storage, '存储权限获取失败');
  }

  Future<void> requestInstallPermission() async {
    if (kIsWeb || !Platform.isAndroid || await Permission.requestInstallPackages.isGranted) return;
    final ok = await _withBanner(
      '应用安装权限使用说明',
      '${zephyr.config.appName}正在向您获取"应用安装权限"，同意后，用于在应用内打开应用的安装页面，以便用户安装最新的应用。',
      () async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return (await Permission.requestInstallPackages.request()).isGranted;
      },
    );
    if (!ok) throw const PermissionException(PermissionType.installPackages, '安装权限获取失败');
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
