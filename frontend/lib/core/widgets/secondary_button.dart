import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../theme/app_text_styles.dart';

/// Outlined white secondary action button (e.g. View on Map, Save Route).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leadingWidget,
    this.isPill = false,
    this.foregroundColor = AppColors.royalCobalt,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leadingWidget;
  final bool isPill;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final shape = isPill
        ? const StadiumBorder()
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          );

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: foregroundColor,
          side: const BorderSide(color: AppColors.outlineVariant),
          shape: shape,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingWidget != null) ...[
              leadingWidget!,
              const SizedBox(width: AppDimensions.gutterMd),
            ] else if (icon != null) ...[
              Icon(icon, size: 18, color: foregroundColor),
              const SizedBox(width: AppDimensions.gutterSm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLg.copyWith(color: foregroundColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
