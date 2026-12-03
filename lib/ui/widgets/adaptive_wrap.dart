import 'package:flutter/material.dart';

import '../breakpoints.dart';

class AdaptiveWrap extends StatelessWidget {
  const AdaptiveWrap({
    super.key,
    required this.children,
    this.spacing = 8,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final double spacing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (!Breakpoints.isCompact(context)) {
      return Padding(
        padding: padding,
        child: Wrap(spacing: spacing, runSpacing: spacing, children: children),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(spacing: spacing, children: children),
    );
  }
}
