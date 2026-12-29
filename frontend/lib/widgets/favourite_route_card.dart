import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/status_chip.dart';
import '../core/widgets/yatrio_card.dart';
import '../models/favourite_route_model.dart';

/// Card representing a user's saved favourite route with Start, Edit, and Remove actions.
class FavouriteRouteCard extends StatelessWidget {
  const FavouriteRouteCard({
    super.key,
    required this.route,
    required this.onStartJourney,
    required this.onEdit,
    required this.onRemove,
  });

  final FavouriteRouteModel route;
  final VoidCallback onStartJourney;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final distanceLabel = route.distanceMeters > 0
        ? '${route.distanceKm.toStringAsFixed(1)} km'
        : 'Distance recalculated on start';
    final durationLabel = route.estimatedMinutes > 0
        ? '~${route.estimatedMinutes} min'
        : 'Dynamic ETA';

    return YatrioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, color: AppColors.coral, size: 20),
              const SizedBox(width: AppDimensions.gutterXs),
              Expanded(
                child: Text(
                  route.routeName,
                  style: AppTextStyles.titleMd,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (route.stops.isNotEmpty)
                StatusChip(
                  label: '${route.stops.length} stops',
                  backgroundColor: AppColors.iceBlue,
                  textColor: AppColors.royalCobalt,
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.gutterXs),
          Text(
            'From: ${route.originName}',
            style: AppTextStyles.bodySm,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            'To: ${route.destinationName}',
            style: AppTextStyles.bodySm,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.gutterXs),
          Text(
            '$distanceLabel • $durationLabel'
            '${route.routeId != null ? ' • Route ${route.routeId}' : ''}',
            style: AppTextStyles.labelSm.copyWith(color: AppColors.royalCobalt),
          ),
          const SizedBox(height: AppDimensions.gutterMd),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onStartJourney,
                  icon: const Icon(Icons.navigation, size: 18),
                  label: const Text('Start Journey'),
                ),
              ),
              const SizedBox(width: AppDimensions.gutterXs),
              IconButton(
                tooltip: 'Edit route',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Remove route',
                icon: const Icon(Icons.delete_outline, color: AppColors.coral),
                onPressed: onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
