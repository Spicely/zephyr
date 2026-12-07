import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/l10n.dart';

class EmptyView extends StatelessWidget {
  final bool? isEmpty;
  final Widget? child, emptyChild;
  final String? emptyText;

  const EmptyView({
    super.key,
    this.child,
    this.emptyChild,
    this.isEmpty,
    this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    final showEmpty = isEmpty ?? false;
    final resolvedText = emptyText ?? S.maybeOf(context)?.noData ?? S.current.noData;
    final placeholder = Center(
      child: emptyChild ??
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              10.verticalSpace,
              Text(resolvedText, style: TextStyle(fontSize: 14.sp, color: Colors.grey)),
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
