import 'package:back_to_desktop/back_to_desktop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class PageShell extends StatefulWidget {
  final Widget? child;
  final VoidCallback? onExitBefore;
  final bool isBackToDesktop;
  final void Function(BuildContext)? onPageTap;

  const PageShell({
    super.key,
    this.child,
    this.onExitBefore,
    this.isBackToDesktop = false,
    this.onPageTap,
  });

  @override
  State<PageShell> createState() => _PageShellState();
}

typedef PageInit = PageShell;

class _PageShellState extends State<PageShell> {
  DateTime? _lastExitAt;

  void _handlePop() {
    if (widget.onExitBefore == null) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      return;
    }
    final now = DateTime.now();
    if (_lastExitAt != null && now.difference(_lastExitAt!) < const Duration(milliseconds: 1500)) {
      SystemNavigator.pop(animated: true);
      return;
    }
    _lastExitAt = now;
    widget.onExitBefore?.call();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (widget.isBackToDesktop && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await BackToDesktop.backToDesktop();
        return;
      }
      if (widget.isBackToDesktop) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        return;
      }
      _handlePop();
    },
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => widget.onPageTap != null ? widget.onPageTap!(context) : FocusManager.instance.primaryFocus?.unfocus(),
      child: widget.child,
    ),
  );
}
