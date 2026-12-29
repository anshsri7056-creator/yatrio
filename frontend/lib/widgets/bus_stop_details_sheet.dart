import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatters.dart';
import '../core/widgets/primary_button.dart';
import '../core/widgets/status_chip.dart';
import '../data/models/osm_bus_stop_model.dart';
import '../models/favourite_stop_model.dart';
import '../providers/favourite_provider.dart';
import '../services/sathi_navigation_engine.dart';

/// Compact bottom sheet showing real OSM bus stop details, favourite toggle,
/// and one-tap navigation without inventing bus schedules.
class BusStopDetailsSheet extends StatelessWidget {
  const BusStopDetailsSheet({
    super.key,
    required this.stop,
    this.userLocation,
    required this.onNavigateToStop,
  });

  final OsmBusStopModel stop;
  final LatLng? userLocation;
  final VoidCallback onNavigateToStop;

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavouriteProvider>();
    final isSaved = favProvider.isStopSaved(stop.osmId);

    final distText = stop.distanceMeters != null
        ? Formatters.distanceMeters(stop.distanceMeters!.round())
        : 'Distance unavailable';
    final directionText = userLocation != null
        ? ' • ${SathiNavigationEngine.relativeDirectionLabel(userLocation!, stop.latLng)}'
        : '';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.gutterLg,
          AppDimensions.gutterMd,
          AppDimensions.gutterLg,
          AppDimensions.gutterLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.gutterMd),
            Row(
              children: [
                Expanded(
                  child: Text(stop.name, style: AppTextStyles.titleLg),
                ),
                IconButton(
                  key: const Key('stop_sheet_favourite_button'),
                  tooltip: isSaved
                      ? 'Remove from Favourite Stops'
                      : 'Add to Favourite Stops',
                  icon: Icon(
                    isSaved ? Icons.favorite : Icons.favorite_border,
                    color: AppColors.coral,
                  ),
                  onPressed: () async {
                    if (isSaved) {
                      final match = favProvider.stops
                          .where((s) => s.osmId == stop.osmId)
                          .firstOrNull;
                      if (match != null) {
                        await favProvider.deleteStop(match.id);
                      }
                    } else {
                      await favProvider.addStop(
                        FavouriteStopModel(
                          id: '',
                          osmId: stop.osmId,
                          osmType: stop.osmType,
                          stopName: stop.name,
                          stopCategory: stop.stopCategory,
                          latitude: stop.latitude,
                          longitude: stop.longitude,
                          tags: stop.tags,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusChip(
                  label: stop.stopCategory.replaceAll('_', ' ').toUpperCase(),
                  backgroundColor: AppColors.iceBlue,
                  textColor: AppColors.royalCobalt,
                ),
                Text('$distText$directionText', style: AppTextStyles.bodySm),
              ],
            ),
            const SizedBox(height: AppDimensions.gutterSm),
            if (stop.routeRef != null || stop.operatorName != null) ...[
              if (stop.routeRef != null)
                Text(
                  'Mapped Routes: ${stop.routeRef}',
                  style: AppTextStyles.bodySm,
                ),
              if (stop.operatorName != null)
                Text(
                  'Operator: ${stop.operatorName}',
                  style: AppTextStyles.bodySm,
                ),
            ] else
              Text(
                'Bus schedule information is currently unavailable.',
                style: AppTextStyles.bodySm.copyWith(
                  color: AppColors.secondaryText,
                ),
              ),
            const SizedBox(height: AppDimensions.gutterMd),
            PrimaryButton(
              label: 'Navigate to Stop',
              icon: Icons.navigation_outlined,
              onPressed: () {
                Navigator.pop(context);
                onNavigateToStop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
