import 'package:material_ui/material_ui.dart';

class AuroraBackdrop extends StatelessWidget {
  final Widget child;
  const AuroraBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD6E0), Color(0xFFD4F0F0), Color(0xFFE0E7FF), Color(0xFFEEDCFF)],
        stops: [0.0, 0.35, 0.65, 1.0],
      ),
    ),
    child: SizedBox.expand(child: child),
  );
}

typedef GradientBackground = AuroraBackdrop;
