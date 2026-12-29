import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// Paired FROM/TO bus-stop search card with clear, GPS, and swap controls.
class LocationSearchField extends StatelessWidget {
  const LocationSearchField({
    super.key,
    required this.fromController,
    required this.toController,
    required this.fromFocusNode,
    required this.toFocusNode,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onClearFrom,
    required this.onClearTo,
    required this.onSwap,
    this.onUseCurrentLocation,
    this.usingCurrentLocation = false,
  });

  final TextEditingController fromController;
  final TextEditingController toController;
  final FocusNode fromFocusNode;
  final FocusNode toFocusNode;
  final ValueChanged<String> onFromChanged;
  final ValueChanged<String> onToChanged;
  final VoidCallback onClearFrom;
  final VoidCallback onClearTo;
  final VoidCallback onSwap;
  final VoidCallback? onUseCurrentLocation;
  final bool usingCurrentLocation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.gutterMd),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StopInputRow(
                  key: const Key('from_stop_input'),
                  controller: fromController,
                  focusNode: fromFocusNode,
                  hintText: usingCurrentLocation
                      ? 'Current GPS Location'
                      : 'From bus stop (e.g. Rohini)',
                  icon: Icons.trip_origin,
                  iconColor: AppColors.green,
                  onChanged: onFromChanged,
                  onClear: onClearFrom,
                  trailingAction: onUseCurrentLocation == null
                      ? null
                      : IconButton(
                          key: const Key('use_gps_from_btn'),
                          tooltip: 'Use current GPS location',
                          icon: Icon(
                            Icons.my_location,
                            size: 18,
                            color: usingCurrentLocation
                                ? AppColors.royalCobalt
                                : AppColors.secondaryText,
                          ),
                          onPressed: onUseCurrentLocation,
                        ),
                ),
                const Divider(height: 12),
                _StopInputRow(
                  key: const Key('to_stop_input'),
                  controller: toController,
                  focusNode: toFocusNode,
                  hintText: 'To bus stop (e.g. Kashmere Gate)',
                  icon: Icons.location_on,
                  iconColor: AppColors.coral,
                  onChanged: onToChanged,
                  onClear: onClearTo,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.gutterXs),
          IconButton(
            key: const Key('swap_from_to_btn'),
            tooltip: 'Swap origin and destination',
            onPressed: onSwap,
            icon: const Icon(
              Icons.swap_vert_rounded,
              color: AppColors.royalCobalt,
            ),
          ),
        ],
      ),
    );
  }
}

class _StopInputRow extends StatelessWidget {
  const _StopInputRow({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.icon,
    required this.iconColor,
    required this.onChanged,
    required this.onClear,
    this.trailingAction,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final IconData icon;
  final Color iconColor;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: AppDimensions.gutterSm),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            style: AppTextStyles.bodyMd,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppTextStyles.bodySm.copyWith(
                color: AppColors.secondaryText,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ),
        ?trailingAction,
        if (controller.text.isNotEmpty)
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.close, size: 18),
            onPressed: onClear,
          ),
      ],
    );
  }
}
