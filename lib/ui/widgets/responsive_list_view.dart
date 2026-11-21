import 'package:flutter/material.dart';

class ResponsiveListView extends StatelessWidget {
  const ResponsiveListView({
    super.key,
    required this.children,
    this.maxContentWidth = 1000,
    this.spacing = 16,
  });

  final List<Widget> children;
  final double maxContentWidth;
  final double spacing;

  static const _minSidePadding = 16.0;

  static const _bottomPadding = 96.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sidePadding = ((constraints.maxWidth - maxContentWidth) / 2)
            .clamp(_minSidePadding, double.infinity);

        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            _minSidePadding,
            sidePadding,
            _bottomPadding,
          ),
          itemCount: children.length,
          itemBuilder: (context, index) => children[index],
          separatorBuilder: (context, index) => SizedBox(height: spacing),
        );
      },
    );
  }
}
