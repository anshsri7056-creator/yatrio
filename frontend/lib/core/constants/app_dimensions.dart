/// Spacing, sizing, shape, and motion tokens from the Yatrio design system.
abstract final class AppDimensions {
  // 4px / 8px Spacing Grid
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;
  static const double section = 32;
  static const double pageMargin = 16;

  // Component Radii
  static const double radiusSm = 6;
  static const double radiusDefault = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusPill = 9999;

  // Layout Bounds & Touch Targets
  static const double maxMobileWidth = 420;
  static const double appBarHeight = 56;
  static const double bottomNavHeight = 64;
  static const double minTouchTarget = 48;

  // Motion Durations
  static const Duration stateChangeDuration = Duration(milliseconds: 120);
  static const Duration surfaceEnterDuration = Duration(milliseconds: 240);
  static const Duration surfaceExitDuration = Duration(milliseconds: 160);
}
