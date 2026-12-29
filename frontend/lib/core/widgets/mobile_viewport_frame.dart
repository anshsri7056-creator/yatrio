import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

/// Constrains wide desktop/tablet viewports to a comfortable mobile phone column
/// while letting narrow phone screens use the full viewport width.
class MobileViewportFrame extends StatelessWidget {
  const MobileViewportFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= AppDimensions.maxMobileWidth + 40) {
          return child;
        }
        return ColoredBox(
          color: AppColors.surfaceContainerHigh,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(
                maxWidth: AppDimensions.maxMobileWidth,
              ),
              decoration: BoxDecoration(
                color: AppColors.mistSurface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRect(child: child),
            ),
          ),
        );
      },
    );
  }
}
