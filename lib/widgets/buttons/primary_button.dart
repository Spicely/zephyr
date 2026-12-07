import 'package:material_ui/material_ui.dart';
import 'package:tap_debouncer/tap_debouncer.dart';

import '../../core/theme/app_theme.dart';

class PrimaryButton extends StatelessWidget {
  final double? width, height;
  final Widget? child;
  final Future<void> Function()? onPressed;
  final Gradient? gradient;

  const PrimaryButton({
    super.key,
    required this.onPressed,
    this.child,
    this.width,
    this.height,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    const borderRadius = BorderRadius.all(Radius.circular(90.0));
    return SizedBox(
      width: width,
      height: height,
      child: TapDebouncer(
        onTap: onPressed,
        builder: (context, onTap) => ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: const RoundedRectangleBorder(borderRadius: borderRadius),
            padding: EdgeInsets.zero,
          ),
          child: Ink(
            decoration: BoxDecoration(
              gradient: onPressed == null ? null : (gradient ?? LinearGradient(colors: context.tokens.gradientColors)),
              borderRadius: borderRadius,
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

typedef ThemeButton = PrimaryButton;
