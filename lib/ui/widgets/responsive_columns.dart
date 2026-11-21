import 'package:flutter/material.dart';

class ResponsiveColumns extends StatelessWidget {
  const ResponsiveColumns({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = 860,
    this.spacing = 16,
    this.primaryFlex = 3,
    this.secondaryFlex = 2,
  });

  final List<Widget> primary;
  final List<Widget> secondary;

  final double breakpoint;
  final double spacing;
  final int primaryFlex;
  final int secondaryFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: spacing,
            children: [...primary, ...secondary],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: spacing,
          children: [
            Expanded(
              flex: primaryFlex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: primary,
              ),
            ),
            Expanded(
              flex: secondaryFlex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: secondary,
              ),
            ),
          ],
        );
      },
    );
  }
}
