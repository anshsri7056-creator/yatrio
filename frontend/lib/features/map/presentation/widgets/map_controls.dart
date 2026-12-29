import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Floating + / - zoom control stack (and optional recenter button) on map views.
class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    this.onRecenter,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback? onRecenter;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onRecenter != null) ...[
          Material(
            color: AppColors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            child: InkWell(
              key: const Key('map_recenter_button'),
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              onTap: onRecenter,
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.my_location,
                  size: 20,
                  color: AppColors.royalCobalt,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.gutterSm),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: AppColors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const Key('map_zoom_in_button'),
                tooltip: 'Zoom in',
                constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                icon: const Icon(Icons.add, color: AppColors.mainText),
                onPressed: onZoomIn,
              ),
              const Divider(height: 1),
              IconButton(
                key: const Key('map_zoom_out_button'),
                tooltip: 'Zoom out',
                constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                icon: const Icon(Icons.remove, color: AppColors.mainText),
                onPressed: onZoomOut,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
