import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

/// Standard white elevated card with hairline outline used across Yatrio.
class YatrioCard extends StatelessWidget {
  const YatrioCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.gutterLg),
    this.onTap,
    this.borderColor = AppColors.outlineVariant,
    this.borderWidth = 1,
    this.backgroundColor = AppColors.white,
    this.borderRadius = AppDimensions.radiusLg,
    this.showShadow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color borderColor;
  final double borderWidth;
  final Color backgroundColor;
  final double borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
