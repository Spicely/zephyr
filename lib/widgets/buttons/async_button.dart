import 'package:material_ui/material_ui.dart';

import '../../core/zephyr.dart';
import '../feedback/widget_theme.dart';

class AsyncButton extends StatefulWidget {
  final Future<void> Function()? onPressed;
  final ButtonStyle? style;
  final Widget? child, loading;

  const AsyncButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.loading,
  });

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await zephyr.tools.exceptionCapture(() => widget.onPressed!());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ElevatedButton(
    style: widget.style,
    onPressed: (widget.onPressed == null || _busy) ? null : _run,
    child: _busy ? (widget.loading ?? widgetTheme.loadingWidget(context)) : widget.child,
  );
}

typedef LoadingButton = AsyncButton;
