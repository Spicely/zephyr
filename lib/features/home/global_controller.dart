import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/menu_item.dart';
import '../../generated/l10n.dart';

class GlobalState {
  final Locale? locale;
  final List<MenuItem> menuItems;

  const GlobalState({this.locale, this.menuItems = const []});

  GlobalState copyWith({
    Locale? locale,
    bool clearLocale = false,
    List<MenuItem>? menuItems,
  }) => GlobalState(
    locale: clearLocale ? null : (locale ?? this.locale),
    menuItems: menuItems ?? this.menuItems,
  );
}

class GlobalController extends Notifier<GlobalState> {
  static const _defaultIcon = 'assets/images/splash.webp';

  @override
  GlobalState build() => const GlobalState();

  void setLocale(Locale? locale) {
    state = state.copyWith(locale: locale, clearLocale: locale == null);
  }

  void setLocaleCode(String? code) {
    if (code == null || code.isEmpty) {
      setLocale(null);
      return;
    }
    setLocale(Locale(code));
  }

  Future<void> fetchMenuItems() async {
    final s = S.current;
    state = state.copyWith(
      menuItems: [
        MenuItem(label: s.tabHome, key: 'home', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: s.tabTemplates, key: 'make_same', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: s.tabWorks, key: 'works', icon: _defaultIcon, activeIcon: _defaultIcon),
        MenuItem(label: s.tabMine, key: 'mine', icon: _defaultIcon, activeIcon: _defaultIcon),
      ],
    );
  }
}

final globalControllerProvider = NotifierProvider<GlobalController, GlobalState>(GlobalController.new);
