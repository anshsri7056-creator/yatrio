import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../offline_transit/models/stop_model.dart';

/// Quick-tap chips for recently selected Delhi GTFS bus stops.
class RecentSearches extends StatelessWidget {
  const RecentSearches({
    super.key,
    required this.stops,
    required this.onSelected,
  });

  final List<GtfsStopModel> stops;
  final ValueChanged<GtfsStopModel> onSelected;

  @override
  Widget build(BuildContext context) {
    if (stops.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Recent Stops',
          style: AppTextStyles.labelSm.copyWith(color: AppColors.secondaryText),
        ),
        const SizedBox(height: AppDimensions.gutterXs),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: stops
              .take(6)
              .map(
                (stop) => ActionChip(
                  avatar: const Icon(Icons.history, size: 15),
                  label: Text(
                    stop.stopName,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () => onSelected(stop),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}
