enum WindowSizeClass {
  compact,
  medium,
  expanded;

  bool get isCompact => this == WindowSizeClass.compact;
  bool get isMedium => this == WindowSizeClass.medium;
  bool get isExpanded => this == WindowSizeClass.expanded;
}

abstract final class Breakpoints {
  static const double compactMax = 768;
  static const double mediumMax = 1200;

  static WindowSizeClass fromWidth(double width) {
    if (width < compactMax) return WindowSizeClass.compact;
    if (width < mediumMax) return WindowSizeClass.medium;
    return WindowSizeClass.expanded;
  }
}
