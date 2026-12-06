import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class EmptyView extends StatelessWidget {
  final bool? isEmpty;
  final Widget? child, emptyChild;
  final String emptyText;

  const EmptyView({
    super.key,
    this.child,
    this.emptyChild,
    this.isEmpty,
    this.emptyText = '暂无数据',
  });

  @override
  Widget build(BuildContext context) {
    final showEmpty = isEmpty ?? false;
    final placeholder = Center(
      child: emptyChild ??
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              10.verticalSpace,
              Text(emptyText, style: TextStyle(fontSize: 14.sp, color: Colors.grey)),
            ],
          ),
    );
    if (child == null) return showEmpty ? placeholder : const SizedBox.shrink();
    return Stack(
      fit: StackFit.passthrough,
      children: [
        IgnorePointer(ignoring: showEmpty, child: child!),
        if (showEmpty) Positioned.fill(child: placeholder),
      ],
    );
  }
}

typedef Empty = EmptyView;
