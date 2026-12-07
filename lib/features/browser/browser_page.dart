import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/layout/page_shell.dart';
import 'browser_controller.dart';

class BrowserPage extends ConsumerWidget {
  final String url, title;

  const BrowserPage({super.key, required this.url, required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = (url: url, title: title);
    final progress = ref.watch(browserControllerProvider(params));
    final webViewController = ref.read(browserControllerProvider(params).notifier).webViewController;

    return PageShell(
      child: Scaffold(
        appBar: AppBar(title: Text(title), centerTitle: true),
        body: Column(
          children: [
            if (progress > 0 && progress < 1)
              LinearProgressIndicator(
                value: progress,
                minHeight: 2,
                backgroundColor: context.tokens.subColor,
                valueColor: AlwaysStoppedAnimation(Theme.of(context).primaryColor),
              ),
            Expanded(child: WebViewWidget(controller: webViewController)),
          ],
        ),
      ),
    );
  }
}
