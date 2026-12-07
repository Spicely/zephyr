import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'async_view.dart';
import 'empty_view.dart';
import 'widget_theme.dart';

class RefreshView extends StatelessWidget {
  final EasyRefreshController controller;
  final Future<void> Function()? onRefresh, onLoadMore;
  final Future<dynamic> Function()? initData;
  final bool Function()? isEmpty;
  final String emptyText;
  final Widget Function(BuildContext context, ScrollPhysics physics) childBuilder;
  final Widget? loadingWidget;

  const RefreshView({
    super.key,
    required this.controller,
    required this.childBuilder,
    this.onRefresh,
    this.onLoadMore,
    this.initData,
    this.isEmpty,
    this.emptyText = '暂无数据',
    this.loadingWidget,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: const Color(0xFF6B7280), fontSize: 14.sp);
    const icon = IconThemeData(color: Color(0xFF6B7280));
    return EasyRefresh.builder(
      controller: controller,
      header: ClassicHeader(
        dragText: '下拉刷新', armedText: '松开刷新', readyText: '刷新中...', processingText: '刷新中...',
        processedText: '刷新成功', noMoreText: '没有更多了', failedText: '刷新失败',
        showMessage: false, textStyle: style, iconTheme: icon,
      ),
      footer: ClassicFooter(
        dragText: '继续上拉', armedText: '松开加载', readyText: '加载中...', processingText: '加载中...',
        processedText: '加载成功', noMoreText: '- 没有更多数据了 -', failedText: '加载失败',
        showMessage: false, noMoreIcon: const SizedBox.shrink(), textStyle: style, iconTheme: icon,
        infiniteOffset: 400, clamping: false,
      ),
      onRefresh: onRefresh,
      onLoad: onLoadMore,
      childBuilder: (ctx, physics) {
        Widget view = childBuilder(ctx, physics);
        if (isEmpty != null) view = EmptyView(isEmpty: isEmpty!(), emptyText: emptyText, child: view);
        if (initData != null) {
          final inner = view;
          view = AsyncView(
            future: initData,
            config: loadingWidget != null ? WidgetTheme(loadingWidget: (_) => loadingWidget!) : null,
            builder: (_) => inner,
          );
        }
        return view;
      },
    );
  }
}

typedef SmartRefresh = RefreshView;
