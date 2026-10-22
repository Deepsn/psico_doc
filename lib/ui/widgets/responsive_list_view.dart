import 'package:flutter/material.dart';

/// A scrollable column whose content is centered and limited in width, so
/// pages read well both on phones and on wide desktop/web windows.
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

  /// Leaves room for a floating action button below the last item.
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
