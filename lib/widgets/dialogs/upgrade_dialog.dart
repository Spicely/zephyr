import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/zephyr.dart';
import '../../gen/assets.gen.dart';
import '../primary_button.dart';

class UpgradeDialog extends StatelessWidget {
  const UpgradeDialog({super.key});

  Widget _buildActions(BuildContext context, bool isForce) {
    if (zephyr.upgrade.isDownloading.value) {
      final val = zephyr.upgrade.progress.value.clamp(0.0, 1.0);
      return Column(
        children: [
          Text('${(val * 100).toStringAsFixed(1)}%', style: TextStyle(fontSize: 10.sp, color: Colors.grey[600], fontWeight: FontWeight.bold)),
          8.verticalSpace,
          LinearProgressIndicator(value: val, minHeight: 8.h, borderRadius: BorderRadius.circular(6), backgroundColor: Colors.grey[300], color: Theme.of(context).primaryColor),
          10.verticalSpace,
          Text('下载中，请稍后', style: TextStyle(fontSize: 16.sp, color: Colors.grey)),
        ],
      );
    }
    final confirm = PrimaryButton(
      height: 42.h,
      onPressed: zephyr.upgrade.upgrade,
      child: Text('立即更新', style: TextStyle(fontSize: 16.sp, color: Colors.black, fontWeight: FontWeight.w500)),
    );
    if (isForce) return confirm;
    return Row(
      spacing: 13.w,
      children: [
        Expanded(
          child: SizedBox(
            height: 42.h,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: BorderSide(color: const Color(0xFF191919), width: 1.w),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.r)),
              ),
              onPressed: () {
                zephyr.upgrade.cancelUpgrade();
                SmartDialog.dismiss(tag: 'upgrade_dialog');
              },
              child: Text('取消更新', style: TextStyle(fontSize: 16.sp, color: Colors.black, fontWeight: FontWeight.w500), maxLines: 1),
            ),
          ),
        ),
        Expanded(child: confirm),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: zephyr.upgrade.data,
    builder: (context, _) {
      final info = zephyr.upgrade.data.value;
      return PopScope(
        canPop: !info.isForceUpgrade,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: MediaQuery.sizeOf(context).height * 0.2),
            child: SizedBox(
              width: 295.w,
              child: Stack(
                children: [
                  Assets.components.upgradeBg.image(width: 295.w, fit: BoxFit.fitWidth),
                  Padding(
                    padding: EdgeInsets.only(top: 160.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('发现新版本', style: TextStyle(fontSize: 23.sp, color: const Color(0xFF1C1C1C), fontWeight: FontWeight.w700)),
                              6.verticalSpace,
                              Text(info.versionCode, style: TextStyle(fontSize: 13.sp, color: const Color(0xFF666666))),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(bottom: Radius.circular(18.r))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('更新内容：', style: TextStyle(fontSize: 13.sp, color: const Color(0xFF333333))),
                              SizedBox(
                                height: 70.h,
                                child: SingleChildScrollView(
                                  child: Html(
                                    data: info.versionDesc,
                                    onLinkTap: (url, _, _) async {
                                      final uri = url != null ? Uri.tryParse(url) : null;
                                      if (uri != null && await canLaunchUrl(uri)) await launchUrl(uri);
                                    },
                                  ),
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeInOut,
                                alignment: Alignment.topCenter,
                                child: ListenableBuilder(
                                  listenable: Listenable.merge([zephyr.upgrade.isDownloading, zephyr.upgrade.progress]),
                                  builder: (ctx, _) => _buildActions(ctx, info.isForceUpgrade),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
