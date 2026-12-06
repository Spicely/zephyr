import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../widgets/cached_image.dart';
import '../../widgets/page_shell.dart';
import 'global_controller.dart';
import 'home_controller.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeControllerProvider);
    final homeController = ref.read(homeControllerProvider.notifier);
    final menuItems = ref.watch(globalControllerProvider.select((s) => s.menuItems));
    final safeIndex = menuItems.isEmpty ? 0 : homeState.currentIndex.clamp(0, menuItems.length - 1);

    return PageShell(
      isBackToDesktop: true,
      child: Scaffold(
        appBar: AppBar(title: const Text('Zephyr'), centerTitle: true),
        body: menuItems.isEmpty
            ? const SizedBox.shrink()
            : PageView(
                controller: homeController.pageController,
                onPageChanged: homeController.onPageChanged,
                children: [
                  for (final e in menuItems)
                    switch (e.key) {
                      'home' => const Center(child: Text('Home')),
                      'make_same' => const Center(child: Text('Templates')),
                      'works' => const Center(child: Text('Works')),
                      'mine' => const Center(child: Text('Profile')),
                      _ => const SizedBox.shrink(),
                    },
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
                      label: e.label,
                    ),
                ],
                onTap: homeController.onChangeIndex,
              ),
      ),
    );
  }
}
