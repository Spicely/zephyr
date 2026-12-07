import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/layout/page_shell.dart';
import 'splash_controller.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(splashControllerProvider.notifier).onReady();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(splashControllerProvider);
    final controller = ref.read(splashControllerProvider.notifier);
    return PageShell(
      child: Scaffold(
        body: controller.splash.image(fit: BoxFit.cover, width: double.infinity, height: double.infinity),
      ),
    );
  }
}
