import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../state/app_state.dart';
import '../../../state/journey_state.dart';
import '../../../state/location_provider.dart';
import '../../../state/map_provider.dart';
import '../../../state/route_provider.dart';
import '../../map/presentation/widgets/transit_map_view.dart';

/// Immersive dark translucent Next Stop Alert overlay matching the Stitch design.
class NextStopAlertScreen extends StatelessWidget {
  const NextStopAlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final journeyState = context.watch<JourneyState>();
    final locProvider = context.watch<LocationProvider>();
    final mapProvider = context.watch<MapProvider>();
    final routeProvider = context.watch<RouteProvider>();

    final stopName = journeyState.hasActiveJourney
        ? journeyState.nextStopName
        : (mapProvider.selectedStop?.name ??
            routeProvider.selectedDestination?.shortName ??
            'Upcoming Stop');
    final meters = journeyState.hasActiveJourney
        ? journeyState.nextStopDistanceMeters
        : 300;
    final isMuted = journeyState.isAlertMuted;

    return Scaffold(
      backgroundColor: AppColors.overlayCharcoal,
      body: Stack(
        fit: StackFit.expand,
        children: [
          TransitMapView(
            mapController: MapController(),
            userLocation: locProvider.currentCoordinates,
            destination: routeProvider.selectedDestination,
            route: routeProvider.activeRoute,
            nearbyStops: mapProvider.nearbyStops,
            isOnline: locProvider.isOnline,
            dimmed: true,
          ),
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.gutterSm),
                    child: IconButton(
                      tooltip: 'Back to navigation',
                      onPressed: () {
                        journeyState.acknowledgeAlert();
                        context.pop();
                      },
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.gutterLg,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 40),
                        padding: const EdgeInsets.fromLTRB(
                          AppDimensions.gutterXl,
                          56,
                          AppDimensions.gutterXl,
                          AppDimensions.gutterXl,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.overlayCharcoal,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusXl,
                          ),
                          border: Border.all(color: AppColors.overlayMuted),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.40),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${AppStrings.tr('nextStop', lang)}\n$stopName',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.headlineLgMobile.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.gutterSm),
                            Text(
                              'in $meters meters',
                              style: AppTextStyles.bodyLg.copyWith(
                                color: AppColors.onPrimaryContainer,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimensions.gutterXl),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton(
                                key: const Key('alert_ok_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.brandAzure,
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () {
                                  ScaffoldMessenger.of(context)
                                      .clearSnackBars();
                                  journeyState.acknowledgeAlert();
                                  context.pop();
                                },
                                child: Text(
                                  'OK',
                                  style: AppTextStyles.labelLg.copyWith(
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.gutterMd),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton(
                                key: const Key('alert_mute_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.overlayMuted,
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () {
                                  journeyState.toggleMuteAlert();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        journeyState.isAlertMuted
                                            ? 'Simulated stop alert banner muted for this ride (no device audio is used).'
                                            : 'Simulated stop alerts unmuted.',
                                      ),
                                    ),
                                  );
                                },
                                child: Text(
                                  isMuted ? 'Muted (Demo)' : 'Mute',
                                  style: AppTextStyles.labelLg.copyWith(
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.brandAzure,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.overlayCharcoal,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.directions_bus,
                            color: AppColors.white,
                            size: 40,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
