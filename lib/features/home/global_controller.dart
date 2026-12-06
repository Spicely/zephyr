import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/menu_item.dart';

class GlobalState {
  final List<MenuItem> menuItems;
  const GlobalState({this.menuItems = const []});

  GlobalState copyWith({List<MenuItem>? menuItems}) =>
      GlobalState(menuItems: menuItems ?? this.menuItems);
}

class GlobalController extends Notifier<GlobalState> {
  static const _defaultIcon = 'assets/images/splash.webp';

  @override
  GlobalState build() => const GlobalState();

  Future<void> fetchMenuItems() async {
    state = state.copyWith(
      menuItems: const [
        MenuItem(label: '首页', key: 'home', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: '做同款', key: 'make_same', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: '作品', key: 'works', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: '我的', key: 'mine', icon: _defaultIcon, activeIcon: _defaultIcon),
      ],
    );
  }
}

final globalControllerProvider = NotifierProvider<GlobalController, GlobalState>(GlobalController.new);
