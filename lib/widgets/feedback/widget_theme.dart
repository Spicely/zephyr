import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

Widget _defaultLoading(BuildContext context) => Center(
  child: SpinKitThreeBounce(size: 20, color: Theme.of(context).colorScheme.primary),
);

Widget _defaultLoadFail(BuildContext context, Object error, VoidCallback reload) => Center(
  child: Text(error is DioException ? (error.message ?? '网络请求失败') : error.toString()),
);

class WidgetTheme {
  final double radius;
  Widget Function(BuildContext context) loadingWidget;
  Widget Function(BuildContext context, Object error, VoidCallback reload) loadFailWidget;

  WidgetTheme({
    this.loadingWidget = _defaultLoading,
    this.loadFailWidget = _defaultLoadFail,
    this.radius = 8,
  });
}

typedef ThemeConfig = WidgetTheme;

final widgetTheme = WidgetTheme();
final themeConfig = widgetTheme;
