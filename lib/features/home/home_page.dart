import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/zephyr.dart';
import '../../generated/l10n.dart';
import '../../widgets/layout/page_shell.dart';
import '../../widgets/media/cached_image.dart';
import 'global_controller.dart';
import 'home_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final homeState = ref.watch(homeControllerProvider);
    final homeController = ref.read(homeControllerProvider.notifier);
    final menuItems = ref.watch(globalControllerProvider.select((st) => st.menuItems));
    final safeIndex = menuItems.isEmpty ? 0 : homeState.currentIndex.clamp(0, menuItems.length - 1);

    String resolveLabel(String key, String fallback) => switch (key) {
      'home' => s.tabHome,
      'make_same' => s.tabTemplates,
      'works' => s.tabWorks,
      'mine' => s.tabMine,
      _ => fallback,
    };

    return PageShell(
      isBackToDesktop: true,
      onExitBefore: () => SmartDialog.showToast(s.pressAgainToExit),
      child: Scaffold(
        appBar: AppBar(title: Text(zephyr.config.appName), centerTitle: true),
        body: menuItems.isEmpty
            ? const SizedBox.shrink()
            : PageView(
                controller: homeController.pageController,
                onPageChanged: homeController.onPageChanged,
                children: [
                  for (final e in menuItems) Center(child: Text(resolveLabel(e.key, e.label))),
                ],
              ),
        bottomNavigationBar: menuItems.length < 2
            ? null
            : BottomNavigationBar(
                currentIndex: safeIndex,
                landscapeLayout: BottomNavigationBarLandscapeLayout.linear,
                elevation: 2.0,
                type: BottomNavigationBarType.fixed,
                selectedFontSize: 15.sp,
                unselectedFontSize: 15.sp,
                selectedItemColor: Colors.black,
                unselectedItemColor: const Color(0xFF818181),
                items: [
                  for (final e in menuItems)
                    BottomNavigationBarItem(
                      icon: e.icon.startsWith('http')
                          ? CachedImage(imageUrl: e.icon, width: 28.w, height: 28.w, fit: BoxFit.cover)
                          : CachedImage(assetUrl: e.icon, width: 28.w, height: 28.w, fit: BoxFit.cover),
                      activeIcon: e.activeIcon.startsWith('http')
                          ? CachedImage(imageUrl: e.activeIcon, width: 28.w, height: 28.w, fit: BoxFit.cover)
                          : CachedImage(assetUrl: e.activeIcon, width: 28.w, height: 28.w, fit: BoxFit.cover),
                      label: resolveLabel(e.key, e.label),
                    ),
                ],
                onTap: homeController.onChangeIndex,
              ),
      ),
    );
  }
}
