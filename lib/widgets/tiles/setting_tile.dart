import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum FieldType { title, value }

class SettingTile extends StatelessWidget {
  final bool showArrow, showDivider;
  final double height, dividerIndex, dividerEndIndex;
  final double? dividerThickness;
  final EdgeInsetsGeometry contentPadding;
  final EdgeInsetsGeometry? margin;
  final EdgeInsets leadingEdgeInsets;
  final Widget? title, leading, value, icon;
  final Color? color, splashColor, iconColor, dividerColor;
  final AlignmentGeometry valueAlignment;
  final VoidCallback? onTap, onLongPress, onTapValue;
  final FieldType fieldType;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final DecorationImage? image;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisAlignment mainAxisAlignment;

  const SettingTile({
    super.key,
    this.splashColor,
    this.showArrow = false,
    this.title,
    this.onTap,
    this.onLongPress,
    this.value,
    this.height = 50.0,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 15),
    this.margin = EdgeInsets.zero,
    this.valueAlignment = Alignment.centerRight,
    this.icon,
    this.fieldType = FieldType.value,
    this.color,
    this.borderRadius,
    this.boxShadow,
    this.showDivider = false,
    this.dividerColor,
    this.dividerThickness,
    this.dividerIndex = 0,
    this.dividerEndIndex = 0,
    this.leading,
    this.leadingEdgeInsets = const EdgeInsets.only(right: 10),
    this.image,
    this.iconColor,
    this.onTapValue,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisAlignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    Widget val = Align(alignment: valueAlignment, child: value);
    if (onTapValue != null) {
      val = GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTapValue, child: val);
    }
    final ttl = title ?? const SizedBox.shrink();

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        borderRadius: borderRadius,
        color: color ?? Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              splashColor: splashColor ?? Theme.of(context).splashColor,
              onLongPress: onLongPress,
              onTap: onTap,
              borderRadius: borderRadius,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: height),
                padding: contentPadding,
                decoration: (boxShadow != null || image != null)
                    ? BoxDecoration(boxShadow: boxShadow, image: image, borderRadius: borderRadius)
                    : null,
                child: Row(
                  crossAxisAlignment: crossAxisAlignment,
                  mainAxisAlignment: mainAxisAlignment,
                  children: [
                    if (leading != null) Padding(padding: leadingEdgeInsets, child: leading),
                    fieldType == FieldType.title ? Expanded(child: ttl) : ttl,
                    fieldType == FieldType.value ? Expanded(child: val) : val,
                    if (showArrow)
                      Padding(
                        padding: EdgeInsets.only(left: 8.w),
                        child: Icon(Icons.chevron_right_rounded, size: 24.sp, color: iconColor ?? const Color(0xFFD1D5DB)),
                      )
                    else if (icon != null)
                      icon!,
                  ],
                ),
              ),
            ),
            if (showDivider)
              Divider(height: dividerThickness ?? 0.5, thickness: dividerThickness, color: dividerColor, indent: dividerIndex, endIndent: dividerEndIndex),
          ],
        ),
      ),
    );
  }
}

typedef ListItem = SettingTile;
