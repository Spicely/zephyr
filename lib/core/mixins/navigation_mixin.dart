import '../../router/app_router.dart';

mixin NavigationMixin {
  void toBrowser(String url, {String? title}) {
    AppRouter.router.pushNamed(
      Routes.browser,
      queryParameters: {'url': url, 'title': title ?? ''},
    );
  }
}

typedef RouterMixin = NavigationMixin;
