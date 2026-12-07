import 'package:material_ui/material_ui.dart';

class SectionDivider extends StatelessWidget {
  final double indent, textSize, dividerHeight;
  final String text;
  final EdgeInsetsGeometry margin;
  final Color? textColor, color;

  const SectionDivider({
    super.key,
    required this.text,
    this.indent = 20,
    this.textColor,
    this.textSize = 14,
    this.margin = const EdgeInsets.symmetric(vertical: 20),
    this.dividerHeight = 0.5,
    this.color,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: margin,
    child: Row(
      children: [
        Expanded(child: Divider(color: color, endIndent: indent, thickness: dividerHeight, height: dividerHeight)),
        Text(text, style: TextStyle(color: textColor ?? Theme.of(context).dividerColor, fontSize: textSize)),
        Expanded(child: Divider(color: color, indent: indent, thickness: dividerHeight, height: dividerHeight)),
      ],
    ),
  );
}

typedef DividerText = SectionDivider;
