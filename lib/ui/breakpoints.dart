import 'package:flutter/widgets.dart';

/// Window-size classes used to adapt layouts from phones to wide web windows.
abstract final class Breakpoints {
  /// Below this width the app uses a bottom navigation bar.
  static const medium = 600.0;

  /// From this width reports are shown side by side with the report list.
  static const expanded = 1100.0;

  /// From this width the navigation rail shows its labels.
  static const large = 1400.0;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;

  static bool isLarge(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= large;
}
