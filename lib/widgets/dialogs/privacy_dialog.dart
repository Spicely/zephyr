import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoAlertDialog, CupertinoDialogAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/mixins/navigation_mixin.dart';
import '../../core/zephyr.dart';
import '../../generated/l10n.dart';

class PrivacyDialog extends StatelessWidget with NavigationMixin {
  final String privacyUrl, userAgreementUrl;
  final VoidCallback? onAgree;

  const PrivacyDialog({super.key, required this.privacyUrl, required this.userAgreementUrl, this.onAgree});

  WidgetSpan _link(String label, String title, String url) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: GestureDetector(
      onTap: () => toBrowser(url, title: title),
      child: Text(label, style: const TextStyle(color: Colors.blue)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      canPop: false,
      child: CupertinoAlertDialog(
        title: Text(s.welcomeApp(zephyr.config.appName)),
        content: SizedBox(
          height: 120,
          child: ListView(
            children: [
              Text(s.privacyIntro),
              Text.rich(
                TextSpan(
                  children: [
                    _link(s.privacyPolicyLink, s.privacyPolicyTitle, privacyUrl),
                    const TextSpan(text: ' '),
                    _link(s.userAgreementLink, s.userAgreementTitle, userAgreementUrl),
                  ],
                ),
              ),
              Text(s.privacyClauses),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: SystemNavigator.pop,
            child: Text(s.disagree, style: const TextStyle(color: Colors.black)),
          ),
          CupertinoDialogAction(
            onPressed: onAgree,
            child: Text(s.agree, style: const TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }
}
