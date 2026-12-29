import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../models/dataset_metadata_model.dart';

/// Displays whether local GTFS offline transit data is active and which city dataset is loaded.
class OfflineStatusIndicator extends StatelessWidget {
  const OfflineStatusIndicator({
    super.key,
    required this.metadata,
    this.errorMessage,
  });

  final DatasetMetadataModel? metadata;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null && metadata == null) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.gutterMd,
          vertical: AppDimensions.gutterXs,
        ),
        decoration: BoxDecoration(
          color: AppColors.errorContainer,
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, size: 16, color: AppColors.coral),
            const SizedBox(width: AppDimensions.gutterXs),
            Expanded(
              child: Text(
                errorMessage!,
                style: AppTextStyles.labelSm.copyWith(color: AppColors.coral),
              ),
            ),
          ],
        ),
      );
    }

    if (metadata == null) return const SizedBox.shrink();

    final label = metadata!.isDemo
        ? 'Offline GTFS Ready • ${metadata!.cityName} (Demo ${metadata!.feedVersion})'
        : 'Offline GTFS Ready • ${metadata!.cityName} (${metadata!.feedVersion})';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.gutterMd,
        vertical: AppDimensions.gutterXs,
      ),
      decoration: BoxDecoration(
        color: AppColors.greenContainer,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(Icons.offline_pin, size: 16, color: AppColors.green),
          const SizedBox(width: AppDimensions.gutterXs),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.labelSm.copyWith(color: AppColors.green),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
