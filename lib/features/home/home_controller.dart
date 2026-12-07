import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomeState {
  final int currentIndex;
  const HomeState({this.currentIndex = 0});

  HomeState copyWith({int? currentIndex}) =>
      HomeState(currentIndex: currentIndex ?? this.currentIndex);
}

class HomeController extends Notifier<HomeState> {
  late PageController pageController;

  @override
  HomeState build() {
    pageController = PageController();
    ref.onDispose(pageController.dispose);
    return const HomeState();
  }

  void onChangeIndex(int index) {
    if (state.currentIndex == index) return;
    state = state.copyWith(currentIndex: index);
    if (pageController.hasClients) pageController.jumpToPage(index);
  }

  void onPageChanged(int index) {
    if (state.currentIndex != index) state = state.copyWith(currentIndex: index);
  }
}

final homeControllerProvider = NotifierProvider.autoDispose<HomeController, HomeState>(HomeController.new);
