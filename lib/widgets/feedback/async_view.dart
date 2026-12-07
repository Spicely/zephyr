import 'package:material_ui/material_ui.dart';

import 'widget_theme.dart';

class AsyncViewController {
  _AsyncViewState<dynamic>? _state;
  void reload() => _state?.reload();
}

typedef FutureLayoutBuilderController = AsyncViewController;

class AsyncView<T> extends StatefulWidget {
  final Widget Function(T) builder;
  final Future<dynamic> Function()? future;
  final AsyncViewController? controller;
  final WidgetTheme? config;
  final Duration? delayed;
  final T? data;

  const AsyncView({
    super.key,
    required this.builder,
    this.future,
    this.config,
    this.data,
    this.controller,
    this.delayed,
  });

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

typedef FutureLayoutBuilder<T> = AsyncView<T>;

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<dynamic> _future = _run();

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(covariant AsyncView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    widget.controller?._state = null;
    super.dispose();
  }

  void reload() {
    if (mounted) setState(() => _future = _run());
  }

  Future<dynamic> _run() async {
    if (widget.future == null) return true;
    final task = widget.future!();
    if (widget.delayed != null && widget.delayed! > Duration.zero) {
      return (await Future.wait([Future<void>.delayed(widget.delayed!), task]))[1];
    }
    return await task;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data != null) return widget.builder(widget.data as T);
    final cfg = widget.config ?? widgetTheme;
    return FutureBuilder<dynamic>(
      future: _future,
      builder: (ctx, snap) {
        if (snap.connectionState != ConnectionState.done) return cfg.loadingWidget(ctx);
        if (snap.hasError) return cfg.loadFailWidget(ctx, snap.error!, reload);
        return widget.builder(snap.data as T);
      },
    );
  }
}
