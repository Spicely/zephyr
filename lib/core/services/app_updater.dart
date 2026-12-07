part of '../zephyr.dart';

class AppUpdater with PermissionMixin {
  AppUpdater._();

  final ValueNotifier<bool> isUpgrade = ValueNotifier(false);
  final ValueNotifier<bool> isDownloading = ValueNotifier(false);
  final ValueNotifier<double> progress = ValueNotifier(0.0);
  final ValueNotifier<UpgradeInfo> data = ValueNotifier(const UpgradeInfo());

  bool isRemoteNewer(String localVersion, String remoteVersion) {
    List<int> parse(String v) => v
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split(RegExp(r'[+-]'))
        .first
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final l = parse(localVersion), r = parse(remoteVersion);
    for (var i = 0; i < math.max(l.length, r.length); i++) {
      final lv = i < l.length ? l[i] : 0;
      final rv = i < r.length ? r[i] : 0;
      if (rv != lv) return rv > lv;
    }
    return false;
  }

  Future<UpgradeInfo> checkUpgrade() async => const UpgradeInfo();
  void noUpgradeToast() {}
  void cancelUpgrade() {
    if (!isDownloading.value) isUpgrade.value = false;
  }

  void inspect({bool callToast = true}) {
    if (isUpgrade.value) return;
    isUpgrade.value = true;
    zephyr.tools.exceptionCapture(
      () async {
        data.value = await checkUpgrade();
        if (!data.value.isUpgrade) {
          isUpgrade.value = false;
          if (callToast) noUpgradeToast();
          return;
        }
        SmartDialog.show(
          tag: 'upgrade_dialog',
          clickMaskDismiss: false,
          backType: SmartBackType.block,
          builder: (_) => const UpgradeDialog(),
        );
      },
      error: (_) => isUpgrade.value = false,
      dioError: (e) {
        isUpgrade.value = false;
        zephyr.error.dioError(e);
      },
    );
  }

  Future<void> upgrade() async {
    final target = data.value.fileUrl.trim();
    if (isDownloading.value || target.isEmpty) return;
    isDownloading.value = true;
    try {
      if (kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) {
        final uri = Uri.tryParse(target);
        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
      final dest = p.join(zephyr.config.directoryPath, 'updates', p.basename(target));
      final saved = await zephyr.tools.downloadTo(target, dest, onProgress: (v) => progress.value = v);
      if (defaultTargetPlatform == TargetPlatform.android) await requestInstallPermission();
      await zephyr.tools.openFile(saved);
    } catch (e) {
      progress.value = 0.0;
      zephyr.logger.e('版本更新失败: $e');
    } finally {
      isUpgrade.value = false;
      isDownloading.value = false;
    }
  }
}
