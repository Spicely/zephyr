import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../generated/l10n.dart';

class CountdownText extends StatefulWidget {
  final int countdown;
  final CountdownController controller;
  final String? label, endLabel;
  final String Function(int time)? builder;
  final Color? primaryColor;
  final VoidCallback? onTimeEnd;

  const CountdownText({
    super.key,
    required this.controller,
    this.countdown = 60,
    this.label,
    this.endLabel,
    this.primaryColor,
    this.builder,
    this.onTimeEnd,
  });

  @override
  State<CountdownText> createState() => _CountdownTextState();
}

typedef CodeTime = CountdownText;
typedef CodeTimeController = CountdownController;
typedef CodeTimeHandle = CountdownHandle;

class _CountdownTextState extends State<CountdownText> {
  Timer? _timer;
  late int _seconds = widget.countdown;
  bool _available = true;
  bool _hasCompletedOnce = false;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(covariant CountdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._state = null;
      widget.controller._state = this;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller._state = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.maybeOf(context) ?? S.current;
    final display = _available
        ? (_hasCompletedOnce ? (widget.endLabel ?? s.resendVerifyCode) : (widget.label ?? s.getVerifyCode))
        : (widget.builder?.call(_seconds) ?? s.resendInSeconds(_seconds));
    return Text(
      display,
      style: TextStyle(fontSize: 12, color: _available ? widget.primaryColor : Theme.of(context).disabledColor),
    );
  }

  Future<void> _startTimer(void Function(CountdownHandle next) func) async {
    if (!_available) return;
    _available = false;
    final completer = Completer<void>();
    func(CountdownHandle(completer));
    try {
      await completer.future;
      if (!mounted) return;
      _timer?.cancel();
      setState(() => _seconds = widget.countdown);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        if (--_seconds <= 0) {
          t.cancel();
          setState(() {
            _seconds = widget.countdown;
            _available = true;
            _hasCompletedOnce = true;
          });
          widget.onTimeEnd?.call();
        } else {
          setState(() {});
        }
      });
    } catch (_) {
      _reset();
    }
  }

  void _reset() {
    _timer?.cancel();
    if (mounted) {
      setState(() {
        _available = true;
        _hasCompletedOnce = false;
        _seconds = widget.countdown;
      });
    }
  }
}

class CountdownHandle {
  final Completer<void> _c;
  const CountdownHandle(this._c);
  void resolve() => !_c.isCompleted ? _c.complete() : null;
  void reject() => !_c.isCompleted ? _c.completeError('rejected') : null;
}

class CountdownController {
  _CountdownTextState? _state;
  void start(void Function(CountdownHandle next) func) => _state?._startTimer(func);
  void reset() => _state?._reset();
  void dispose() => _state = null;
}
