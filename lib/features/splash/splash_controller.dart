import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import '../../core/mixins/navigation_mixin.dart';
import '../../core/platform/platform_adapter.dart';
import '../../core/zephyr.dart';
import '../../gen/assets.gen.dart';
import '../../router/app_router.dart';
import '../../widgets/dialogs/privacy_dialog.dart';
import '../home/global_controller.dart';

class SplashController extends Notifier<void> with NavigationMixin {
  static const _privacyTag = 'privacy_dialog';

  final AssetGenImage splash = Assets.images.splash;
  bool _initialized = false;

  @override
  void build() {}

  void onReady() {
    if (_initialized) return;
    _initialized = true;

    if (zephyr.db.config.isAgreement) {
      unawaited(onAgree());
      return;
    }

    SmartDialog.show(
      tag: _privacyTag,
      useSystem: true,
      clickMaskDismiss: false,
      backType: SmartBackType.block,
      builder: (_) => PrivacyDialog(
        privacyUrl: 'https://www.google.com',
        userAgreementUrl: 'https://www.google.com',
        onAgree: () async {
          await SmartDialog.dismiss(tag: _privacyTag);
          await onAgree();
        },
      ),
    );
  }

  Future<void> onAgree() async {
    initCrashReporter(
      androidAppId: zephyr.config.sdkConfig.buglyAndroidAppId,
      iOSAppId: zephyr.config.sdkConfig.buglyIosAppId,
    );
    await Future.wait([
      zephyr.db.config.setAgreement(true),
      ref.read(globalControllerProvider.notifier).fetchMenuItems(),
    ]);
    if (!ref.mounted) return;

    final ctx = rootNavigatorKey.currentContext;
    if (ctx != null && ctx.mounted) {
      for (final item in ref.read(globalControllerProvider).menuItems) {
        if (item.icon.startsWith('http')) {
          unawaited(precacheImage(CachedNetworkImageProvider(item.icon), ctx, onError: (_, _) {}));
        }
        if (item.activeIcon.startsWith('http')) {
          unawaited(precacheImage(CachedNetworkImageProvider(item.activeIcon), ctx, onError: (_, _) {}));
        }
      }
    }
    goHome();
  }
}

final splashControllerProvider = NotifierProvider.autoDispose<SplashController, void>(SplashController.new);
