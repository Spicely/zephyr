import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/zephyr.dart';
import '../../gen/assets.gen.dart';
import '../../generated/l10n.dart';
import '../buttons/primary_button.dart';

class UpgradeDialog extends StatelessWidget {
  const UpgradeDialog({super.key});

  static List<InlineSpan> _parseHtmlSpans(String raw) {
    final normalized = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>|</li>', caseSensitive: false), '\n');
    final linkReg = RegExp(r'<a\s+[^>]*href=["\x27]([^"\x27]+)["\x27][^>]*>(.*?)</a>', caseSensitive: false, dotAll: true);
    final spans = <InlineSpan>[];
    var cursor = 0;

    String stripTags(String s) => s.replaceAll(RegExp(r'<[^>]*>'), '');

    for (final m in linkReg.allMatches(normalized)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: stripTags(normalized.substring(cursor, m.start))));
      }
      final href = m.group(1) ?? '';
      final label = stripTags(m.group(2) ?? href);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () async {
              final uri = Uri.tryParse(href);
              if (uri != null && await canLaunchUrl(uri)) await launchUrl(uri);
            },
            child: Text(label, style: TextStyle(fontSize: 12.sp, color: Colors.blue, decoration: TextDecoration.underline)),
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < normalized.length) {
      spans.add(TextSpan(text: stripTags(normalized.substring(cursor))));
    }
    return spans;
  }

  Widget _buildActions(BuildContext context, bool isForce) {
    final s = S.of(context);
    if (zephyr.upgrade.isDownloading.value) {
      final val = zephyr.upgrade.progress.value.clamp(0.0, 1.0);
      return Column(
        children: [
          Text('${(val * 100).toStringAsFixed(1)}%', style: TextStyle(fontSize: 10.sp, color: Colors.grey[600], fontWeight: FontWeight.bold)),
          8.verticalSpace,
          LinearProgressIndicator(value: val, minHeight: 8.h, borderRadius: BorderRadius.circular(6), backgroundColor: Colors.grey[300], color: Theme.of(context).primaryColor),
          10.verticalSpace,
          Text(s.downloadingWait, style: TextStyle(fontSize: 16.sp, color: Colors.grey)),
        ],
      );
    }
    final confirm = PrimaryButton(
      height: 42.h,
      onPressed: zephyr.upgrade.upgrade,
      child: Text(s.upgradeNow, style: TextStyle(fontSize: 16.sp, color: Colors.black, fontWeight: FontWeight.w500)),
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
              child: Text(s.cancelUpgrade, style: TextStyle(fontSize: 16.sp, color: Colors.black, fontWeight: FontWeight.w500), maxLines: 1),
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
      final s = S.of(context);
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
                              Text(s.newVersionFound, style: TextStyle(fontSize: 23.sp, color: const Color(0xFF1C1C1C), fontWeight: FontWeight.w700)),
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
                              Text(s.updateContentLabel, style: TextStyle(fontSize: 13.sp, color: const Color(0xFF333333))),
                              4.verticalSpace,
                              SizedBox(
                                height: 70.h,
                                child: SingleChildScrollView(
                                  child: Text.rich(
                                    TextSpan(
                                      style: TextStyle(fontSize: 12.sp, height: 1.45, color: const Color(0xFF4B5563)),
                                      children: _parseHtmlSpans(info.versionDesc),
                                    ),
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
