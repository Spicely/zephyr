import 'package:material_ui/material_ui.dart';

class KeepAliveBox extends StatefulWidget {
  final Widget child;
  const KeepAliveBox({super.key, required this.child});

  @override
  State<KeepAliveBox> createState() => _KeepAliveBoxState();
}

class _KeepAliveBoxState extends State<KeepAliveBox> with AutomaticKeepAliveClientMixin<KeepAliveBox> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

typedef AutoKeep = KeepAliveBox;
