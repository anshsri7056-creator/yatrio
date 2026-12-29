import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/location_model.dart';
import '../../../../data/models/osm_bus_stop_model.dart';
import '../../../../data/models/route_model.dart';
import '../../../../data/sources/offline_cache_service.dart';
import '../../../../data/sources/osm_tile_service.dart';
import '../../../../models/navigation_model.dart';
import '../../../navigation/widgets/bus_stop_marker.dart';
import '../../../navigation/widgets/demo_bus_marker.dart';

/// Interactive OpenStreetMap view displaying live GPS, destination, Overpass bus stops,
/// GTFS journey stops, demo bus marker, and route polylines with SQLite tile caching.
class TransitMapView extends StatefulWidget {
  const TransitMapView({
    super.key,
    required this.mapController,
    this.userLocation,
    this.simulatedBusLocation,
    this.isDemoMode = false,
    this.destination,
    this.route,
    this.nearbyStops = const [],
    this.journeyStops = const [],
    this.currentStopIndex = 0,
    this.selectedJourneyStopIndex,
    this.journeyStopOsmIds = const {},
    this.nextUpcomingStopOsmId,
    this.selectedStop,
    this.onStopTap,
    this.onJourneyStopTap,
    this.isOnline = true,
    this.dimmed = false,
  });

  final MapController mapController;
  final LatLng? userLocation;
  final LatLng? simulatedBusLocation;
  final bool isDemoMode;
  final LocationModel? destination;
  final OsmRouteModel? route;
  final List<OsmBusStopModel> nearbyStops;
  final List<NavigationStop> journeyStops;
  final int currentStopIndex;
  final int? selectedJourneyStopIndex;
  final Set<int> journeyStopOsmIds;
  final int? nextUpcomingStopOsmId;
  final OsmBusStopModel? selectedStop;
  final ValueChanged<OsmBusStopModel>? onStopTap;
  final void Function(NavigationStop stop, int index)? onJourneyStopTap;
  final bool isOnline;
  final bool dimmed;

  @override
  State<TransitMapView> createState() => _TransitMapViewState();
}

class _TransitMapViewState extends State<TransitMapView> {
  late final TileProvider _tileProvider;

  @override
  void initState() {
    super.initState();
    _tileProvider = CachedOsmTileProvider(cacheService: OfflineCacheService());
  }

  LatLng? get _initialCenter {
    if (widget.simulatedBusLocation != null) return widget.simulatedBusLocation;
    if (widget.userLocation != null) return widget.userLocation;
    if (widget.destination != null) return widget.destination!.latLng;
    if (widget.route != null && widget.route!.polylinePoints.isNotEmpty) {
      return widget.route!.polylinePoints.first;
    }
    if (widget.journeyStops.isNotEmpty) return widget.journeyStops.first.latLng;
    if (widget.nearbyStops.isNotEmpty) return widget.nearbyStops.first.latLng;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final center = _initialCenter;
    if (center == null) {
      return Container(
        color: AppColors.mistSurface,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppDimensions.gutterXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_searching_rounded,
              size: 56,
              color: AppColors.royalCobalt,
            ),
            const SizedBox(height: AppDimensions.gutterMd),
            Text(
              'Waiting for GPS or Destination',
              style: AppTextStyles.titleMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.gutterXs),
            Text(
              'Enable GPS to detect your current location or search any city, area, or landmark above.',
              style: AppTextStyles.bodySm,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final routePoints = widget.route?.polylinePoints ?? const [];

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: Opacity(
            opacity: widget.dimmed ? 0.55 : 1.0,
            child: FlutterMap(
            mapController: widget.mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 14.0,
              minZoom: 3.0,
              maxZoom: 18.5,
            ),
            children: [
              TileLayer(
                urlTemplate: ApiConstants.osmTileUrlTemplate,
                userAgentPackageName: ApiConstants.osmPackageName,
                tileProvider: _tileProvider,
              ),
              if (routePoints.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 5.5,
                      color: AppColors.royalCobalt,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (widget.journeyStops.isNotEmpty)
                    ...widget.journeyStops.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final stop = entry.value;
                      final nextIdx = (widget.currentStopIndex + 1)
                          .clamp(0, widget.journeyStops.length - 1);
                      final visualState = idx < widget.currentStopIndex
                          ? JourneyStopVisualState.completed
                          : (idx == widget.currentStopIndex
                              ? JourneyStopVisualState.current
                              : (idx == nextIdx
                                  ? JourneyStopVisualState.next
                                  : JourneyStopVisualState.upcoming));
                      final isSelected = widget.selectedJourneyStopIndex == idx;
                      final showLabel = visualState == JourneyStopVisualState.next ||
                          visualState == JourneyStopVisualState.current ||
                          isSelected;
                      return Marker(
                        point: stop.latLng,
                        width: showLabel ? 140 : 40,
                        height: showLabel ? 64 : 40,
                        alignment: Alignment.bottomCenter,
                        child: BusStopMarker(
                          stop: stop,
                          sequenceNumber: idx + 1,
                          visualState: visualState,
                          isSelected: isSelected,
                          onTap: () => widget.onJourneyStopTap?.call(stop, idx),
                        ),
                      );
                    })
                  else
                    ...widget.nearbyStops.map(
                    (stop) {
                      final isSelected = widget.selectedStop?.osmId == stop.osmId;
                      final isNext = widget.nextUpcomingStopOsmId != null &&
                          widget.nextUpcomingStopOsmId == stop.osmId;
                      final isJourney = widget.journeyStopOsmIds.contains(stop.osmId);

                      final double markerSize = isNext
                          ? 46
                          : (isSelected ? 42 : (isJourney ? 38 : 32));
                      final Color fillColor = isNext
                          ? AppColors.amber
                          : (isSelected
                              ? AppColors.coral
                              : (isJourney || stop.isStation
                                  ? AppColors.brandNavy
                                  : AppColors.white));
                      final Color borderColor = isNext
                          ? AppColors.white
                          : (stop.isStation
                              ? AppColors.white
                              : AppColors.royalCobalt);

                      return Marker(
                        point: stop.latLng,
                        width: markerSize,
                        height: markerSize,
                        child: GestureDetector(
                          onTap: () => widget.onStopTap?.call(stop),
                          child: Tooltip(
                            message: isNext ? 'Next: ${stop.name}' : stop.name,
                            child: Container(
                              decoration: BoxDecoration(
                                color: fillColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: borderColor,
                                  width: isNext ? 3 : 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                stop.isStation
                                    ? Icons.directions_bus_filled
                                    : Icons.directions_bus,
                                size: isNext ? 24 : (isSelected ? 22 : 16),
                                color: (isNext || isSelected || isJourney || stop.isStation)
                                    ? AppColors.white
                                    : AppColors.royalCobalt,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (widget.destination != null)
                    Marker(
                      point: widget.destination!.latLng,
                      width: 44,
                      height: 44,
                      child: Tooltip(
                        message: widget.destination!.shortName,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.coral,
                          size: 40,
                        ),
                      ),
                    ),
                  if (widget.userLocation != null)
                    Marker(
                      point: widget.userLocation!,
                      width: 32,
                      height: 32,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.royalCobalt.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppColors.royalCobalt,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.white, width: 2.5),
                          ),
                        ),
                      ),
                    ),
                  if (widget.isDemoMode && widget.simulatedBusLocation != null)
                    Marker(
                      point: widget.simulatedBusLocation!,
                      width: 64,
                      height: 60,
                      alignment: Alignment.center,
                      child: const DemoBusMarker(),
                    ),
                ],
              ),
            ],
          ),
        ),
        ),
        if (!widget.dimmed)
          Positioned(
            left: AppDimensions.gutterMd,
            bottom: AppDimensions.gutterSm,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.gutterSm,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Text(
                widget.isOnline
                    ? '© OpenStreetMap contributors'
                    : 'Offline Mode • Cached OSM Data',
                style: AppTextStyles.labelSm.copyWith(
                  color: widget.isOnline
                      ? AppColors.secondaryText
                      : AppColors.amber,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
