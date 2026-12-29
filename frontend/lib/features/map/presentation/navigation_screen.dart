import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../providers/voice_assistant_provider.dart';
import '../../../state/location_provider.dart';
import '../../../state/map_provider.dart';
import '../../../state/route_provider.dart';
import 'widgets/map_controls.dart';
import 'widgets/transit_map_view.dart';

/// Full-screen OSM navigation view using live GPS and OSRM route geometry.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final MapController _mapController = MapController();

  void _zoomIn() {
    try {
      final camera = _mapController.camera;
      _mapController.move(camera.center, (camera.zoom + 1.0).clamp(3.0, 18.5));
    } catch (_) {}
  }

  void _zoomOut() {
    try {
      final camera = _mapController.camera;
      _mapController.move(camera.center, (camera.zoom - 1.0).clamp(3.0, 18.5));
    } catch (_) {}
  }

  Future<void> _recenter() async {
    final locProvider = context.read<LocationProvider>();
    final coords =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted || coords == null) return;
    try {
      _mapController.move(coords, 15.5);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final locProvider = context.watch<LocationProvider>();
    final mapProvider = context.watch<MapProvider>();
    final routeProvider = context.watch<RouteProvider>();
    final route = routeProvider.activeRoute;
    final dest = routeProvider.selectedDestination;

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          TransitMapView(
            mapController: _mapController,
            userLocation: locProvider.currentCoordinates,
            destination: dest,
            route: route,
            nearbyStops: mapProvider.nearbyStops,
            selectedStop: mapProvider.selectedStop,
            isOnline: locProvider.isOnline,
            onStopTap: mapProvider.selectStop,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.gutterLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  YatrioCard(
                    showShadow: true,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => context.pop(),
                        ),
                        const SizedBox(width: AppDimensions.gutterXs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dest?.shortName ?? 'Live Navigation',
                                style: AppTextStyles.titleMd,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                route != null
                                    ? '${route.distanceKm.toStringAsFixed(1)} km • '
                                        '~${route.durationMinutes} min'
                                    : 'Follow the highlighted route',
                                style: AppTextStyles.bodySm,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Sathi Voice Assistant',
                          icon: const Icon(Icons.mic, color: AppColors.royalCobalt),
                          onPressed: () =>
                              context.read<VoiceAssistantProvider>().openPanel(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: AppDimensions.gutterLg,
            bottom: 140,
            child: MapControls(
              onZoomIn: _zoomIn,
              onZoomOut: _zoomOut,
              onRecenter: _recenter,
            ),
          ),
          Positioned(
            left: AppDimensions.gutterLg,
            right: AppDimensions.gutterLg,
            bottom: AppDimensions.gutterLg,
            child: SafeArea(
              top: false,
              child: YatrioCard(
                showShadow: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            route != null
                                ? '${route.durationMinutes} min (${route.distanceKm.toStringAsFixed(1)} km)'
                                : 'No active route',
                            style: AppTextStyles.titleMd,
                          ),
                          Text(
                            locProvider.currentAddress?.shortName ??
                                'GPS tracking active',
                            style: AppTextStyles.bodySm,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
                      onPressed: () {
                        routeProvider.clearRoute();
                        context.pop();
                      },
                      child: const Text('End'),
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
