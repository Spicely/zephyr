import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/zephyr.dart';
import '../../router/app_router.dart';

class PrivacyDialog extends StatelessWidget {
  final String privacyUrl, userAgreementUrl;
  final VoidCallback? onAgree;

  const PrivacyDialog({super.key, required this.privacyUrl, required this.userAgreementUrl, this.onAgree});

  WidgetSpan _link(String label, String title, String url) => WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: GestureDetector(
      onTap: () => AppRouter.router.pushNamed(Routes.browser, queryParameters: {'url': url, 'title': title}),
      child: Text(label, style: const TextStyle(color: Colors.blue)),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: CupertinoAlertDialog(
      title: Text('欢迎使用 ${zephyr.config.appName}'),
      content: SizedBox(
        height: 120,
        child: ListView(
          children: [
            const Text('我们非常重视您的隐私保护，特此向您说明我们如何收集、使用、存储和保护您的个人信息。'),
            Text.rich(TextSpan(children: [_link('《隐私协议》', '隐私协议', privacyUrl), _link('《用户协议》', '用户协议', userAgreementUrl)])),
            const Text(
              '请仔细阅读并理解以下隐私政策：\n'
              '1. 我们会收集您的设备信息、位置信息、日志信息等，以便为您提供更好的服务和体验。\n'
              '2. 我们会使用您的个人信息进行数据分析，以便为您提供个性化的服务和推荐。\n'
              '3. 我们会采取合理的安全措施保护您的个人信息，防止未经授权的访问、使用、披露或破坏。\n'
              '4. 您有权访问、修改、删除您的个人信息，并有权要求我们停止收集、使用您的个人信息。\n'
              '5. 我们会根据法律法规的要求，及时更新隐私政策，并在必要时通知您。',
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => (!kIsWeb && Platform.isAndroid) ? SystemNavigator.pop() : exit(0),
          child: const Text('不同意', style: TextStyle(color: Colors.black)),
        ),
        CupertinoDialogAction(onPressed: onAgree, child: const Text('同意', style: TextStyle(color: Colors.blue))),
      ],
    ),
  );
}
