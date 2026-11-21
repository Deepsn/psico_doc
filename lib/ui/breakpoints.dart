import 'package:flutter/widgets.dart';

abstract final class Breakpoints {
  static const medium = 600.0;

  static const expanded = 1100.0;

  static const large = 1400.0;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;

  static bool isLarge(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= large;
}
