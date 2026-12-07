import 'package:material_ui/material_ui.dart';

class GridBox extends StatelessWidget {
  final List<Widget> children;
  final int crossAxisCount;
  final double mainAxisSpacing, crossAxisSpacing, childAspectRatio;
  final EdgeInsetsGeometry padding, margin;
  final Color? color;
  final BoxDecoration? decoration;
  final double? height;

  const GridBox({
    super.key,
    this.children = const [],
    this.crossAxisCount = 4,
    this.mainAxisSpacing = 4,
    this.crossAxisSpacing = 5.0,
    this.childAspectRatio = 1.0,
    this.padding = const EdgeInsets.symmetric(vertical: 6),
    this.decoration,
    this.margin = EdgeInsets.zero,
    this.color,
    this.height,
  });

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    margin: margin,
    padding: padding,
    decoration: decoration ?? (color != null ? BoxDecoration(color: color) : null),
    child: GridView.builder(
      padding: EdgeInsets.zero,
      itemCount: children.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (_, i) => children[i],
    ),
  );
}

class GridItem extends StatelessWidget {
  final double? width, height;
  final Widget? image, label;
  final EdgeInsetsGeometry textMargin, padding;
  final VoidCallback? onTap;
  final CrossAxisAlignment crossAxisAlignment;
  final BoxDecoration? decoration;

  const GridItem({
    super.key,
    this.width,
    this.height,
    this.image,
    this.label,
    this.textMargin = const EdgeInsets.only(top: 5),
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.decoration,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      padding: padding,
      width: width ?? double.infinity,
      height: height,
      decoration: decoration,
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (image != null) image!,
          if (label != null) Padding(padding: textMargin, child: label!),
        ],
      ),
    ),
  );
}
