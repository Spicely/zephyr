import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef BrowserParams = ({String url, String title});

class BrowserController extends Notifier<double> {
  BrowserController(this.params);

  final BrowserParams params;
  late final WebViewController webViewController;

  @override
  double build() {
    webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (ref.mounted) state = progress / 100.0;
          },
        ),
      );
    loadUrl();
    return 0.0;
  }

  void loadUrl() {
    final raw = params.url.trim();
    if (raw.isEmpty) return;
    final normalized = raw.contains('://') ? raw : 'https://$raw';
    final uri = Uri.tryParse(normalized);
    if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
      webViewController.loadRequest(uri);
    }
  }
}

final browserControllerProvider =
    NotifierProvider.autoDispose.family<BrowserController, double, BrowserParams>(BrowserController.new);
