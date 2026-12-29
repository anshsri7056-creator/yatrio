import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../state/app_state.dart';
import '../../../state/location_provider.dart';
import '../../../state/map_provider.dart';
import '../../../state/route_provider.dart';
import 'widgets/transit_map_view.dart';

/// Live GPS & nearby bus stop tracking screen backed by OpenStreetMap.
class LiveBusTrackingScreen extends StatefulWidget {
  const LiveBusTrackingScreen({super.key, this.routeId = 'route_12a'});

  final String routeId;

  @override
  State<LiveBusTrackingScreen> createState() => _LiveBusTrackingScreenState();
}

class _LiveBusTrackingScreenState extends State<LiveBusTrackingScreen> {
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final locProvider = context.read<LocationProvider>();
    final mapProvider = context.read<MapProvider>();
    final coords = await locProvider.detectCurrentLocation();
    if (!mounted || coords == null) return;
    await mapProvider.loadNearbyBusStops(coords, force: true);
    try {
      _mapController.move(coords, 14.5);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final locProvider = context.watch<LocationProvider>();
    final mapProvider = context.watch<MapProvider>();
    final routeProvider = context.watch<RouteProvider>();

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(
        title: AppStrings.tr('liveBusTracking', lang),
        showBackButton: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          TransitMapView(
            mapController: _mapController,
            userLocation: locProvider.currentCoordinates,
            destination: routeProvider.selectedDestination,
            route: routeProvider.activeRoute,
            nearbyStops: mapProvider.nearbyStops,
            selectedStop: mapProvider.selectedStop,
            isOnline: locProvider.isOnline,
            onStopTap: mapProvider.selectStop,
          ),
          Positioned(
            left: AppDimensions.gutterLg,
            right: AppDimensions.gutterLg,
            bottom: AppDimensions.gutterXl,
            child: SafeArea(
              top: false,
              child: YatrioCard(
                showShadow: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Nearby Transit Stops',
                            style: AppTextStyles.titleLg,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.gutterSm),
                        StatusChip(
                          label: '${mapProvider.nearbyStops.length} Mapped',
                          backgroundColor: AppColors.iceBlue,
                          textColor: AppColors.royalCobalt,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.gutterXs),
                    Text(
                      'Live bus numbers require an operator feed. Showing real OSM bus stops and stations near you.',
                      style: AppTextStyles.bodySm,
                    ),
                    const SizedBox(height: AppDimensions.gutterMd),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh GPS & Stops'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
