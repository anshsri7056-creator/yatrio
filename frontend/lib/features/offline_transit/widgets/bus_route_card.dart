import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../models/offline_journey_option.dart';

/// Displays an offline GTFS direct or 1-transfer bus connection with scheduled timings.
class OfflineBusRouteCard extends StatelessWidget {
  const OfflineBusRouteCard({
    super.key,
    required this.option,
    required this.onTap,
    this.onViewStops,
  });

  final OfflineJourneyOption option;
  final VoidCallback onTap;
  final VoidCallback? onViewStops;

  @override
  Widget build(BuildContext context) {
    final firstLeg = option.legs.first;
    final lastLeg = option.legs.last;
    final dep = DistanceCalculator.formatGtfsTime(firstLeg.departureSeconds);
    final arr = DistanceCalculator.formatGtfsTime(lastLeg.arrivalSeconds);
    final totalStops = option.legs.fold<int>(
      0,
      (sum, leg) => sum + leg.intermediateStops.length,
    );

    return YatrioCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                label: option.summaryBusNumbers,
                backgroundColor: AppColors.royalCobalt,
                textColor: AppColors.white,
              ),
              const SizedBox(width: AppDimensions.gutterSm),
              StatusChip(
                label: option.isDirect
                    ? 'Direct'
                    : '${option.transferCount} Transfer',
                backgroundColor: AppColors.iceBlue,
                textColor: AppColors.royalCobalt,
              ),
              const Spacer(),
              Text(
                '${option.totalDurationMinutes} min',
                style: AppTextStyles.titleSm.copyWith(color: AppColors.green),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.gutterSm),
          Text(
            '${firstLeg.boardingStop.stopName} → ${lastLeg.alightingStop.stopName}',
            style: AppTextStyles.titleSm,
            overflow: TextOverflow.ellipsis,
          ),
          if (firstLeg.agencyName.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              firstLeg.agencyName,
              style: AppTextStyles.labelSm.copyWith(
                color: AppColors.secondaryText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Scheduled: $dep – $arr • $totalStops stops',
            style: AppTextStyles.bodySm,
          ),
          if (!option.isDirect && option.legs.length > 1) ...[
            const SizedBox(height: 2),
            Text(
              'Transfer at ${firstLeg.alightingStop.stopName}',
              style: AppTextStyles.labelSm.copyWith(color: AppColors.amber),
            ),
          ],
          if (option.walkingMeters > 0)
            Text(
              'Walk ${option.walkingMeters.round()} m to boarding stop',
              style: AppTextStyles.labelSm.copyWith(
                color: AppColors.secondaryText,
              ),
            ),
          if (onViewStops != null) ...[
            const SizedBox(height: AppDimensions.gutterSm),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onViewStops,
                  icon: const Icon(Icons.format_list_numbered, size: 16),
                  label: const Text('View Stops'),
                ),
                const SizedBox(width: AppDimensions.gutterSm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Start Navigation'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
