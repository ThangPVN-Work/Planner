import 'package:material_ui/material_ui.dart';

class ContentConstraints extends StatelessWidget {
  const ContentConstraints({
    super.key,
    required this.child,
    this.maxWidth = 1240,
    this.padding = const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: MediaQuery.sizeOf(context).width < 600
              ? const EdgeInsets.all(12)
              : padding,
          child: child,
        ),
      ),
    );
  }
}
