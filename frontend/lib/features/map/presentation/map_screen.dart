import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/location/location_permission.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/yatrio_app_bar.dart';
import '../../../core/widgets/yatrio_card.dart';
import '../../../data/models/bus_route.dart';
import '../../../data/models/location_model.dart';
import '../../../data/models/osm_bus_stop_model.dart';
import '../../../models/favourite_route_model.dart';
import '../../../models/navigation_model.dart';
import '../../../providers/favourite_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/voice_assistant_provider.dart';
import '../../../state/app_state.dart';
import '../../../state/location_provider.dart';
import '../../../state/map_provider.dart';
import '../../../state/route_provider.dart';
import '../../../widgets/bus_stop_details_sheet.dart';
import 'widgets/map_controls.dart';
import 'widgets/transit_map_view.dart';

/// Interactive OpenStreetMap tab with live GPS, Nominatim search, Overpass stops, and OSRM routing.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.initialRoute});

  final BusRoute? initialRoute;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLocationAndStops());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initLocationAndStops() async {
    if (!mounted) return;
    final locProvider = context.read<LocationProvider>();
    final mapProvider = context.read<MapProvider>();
    final coords =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted || coords == null) return;
    await mapProvider.loadNearbyBusStops(coords);
    _safeMoveMap(coords, 14.5);
  }

  void _safeMoveMap(dynamic center, double zoom) {
    try {
      _mapController.move(center, zoom);
    } catch (_) {
      // MapController may not be attached yet during initial build or widget tests.
    }
  }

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

  Future<void> _recenterOnUser() async {
    final locProvider = context.read<LocationProvider>();
    final mapProvider = context.read<MapProvider>();
    final coords = await locProvider.detectCurrentLocation();
    if (!mounted || coords == null) return;
    mapProvider.setFollowUser(true);
    _safeMoveMap(coords, 15.0);
    await mapProvider.loadNearbyBusStops(coords, force: true);
  }

  Future<void> _selectDestination(LocationModel destination) async {
    _searchController.text = destination.shortName;
    _searchFocusNode.unfocus();
    setState(() => _showSuggestions = false);

    final locProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final mapProvider = context.read<MapProvider>();
    mapProvider.selectStop(null);

    final origin =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted) return;

    if (origin == null) {
      _safeMoveMap(destination.latLng, 14.5);
      await mapProvider.loadNearbyBusStops(destination.latLng, force: true);
      return;
    }

    await routeProvider.setDestinationAndCalculateRoute(
      origin: origin,
      destination: destination,
    );
    if (!mounted) return;

    final route = routeProvider.activeRoute;
    if (route != null && route.polylinePoints.length > 1) {
      try {
        final bounds = LatLngBounds.fromPoints(route.polylinePoints);
        _mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(56)),
        );
      } catch (_) {}
    } else {
      _safeMoveMap(destination.latLng, 14.0);
    }
  }

  Future<void> _routeToBusStop(OsmBusStopModel stop) async {
    final locProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final origin =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted || origin == null) return;

    final destModel = LocationModel(
      displayName: stop.name,
      shortName: stop.name,
      latitude: stop.latitude,
      longitude: stop.longitude,
      osmType: stop.osmType,
      osmId: stop.osmId,
    );
    await routeProvider.setDestinationAndCalculateRoute(
      origin: origin,
      destination: destModel,
    );
  }

  Future<void> _saveCurrentRouteToFavourites() async {
    final route = context.read<RouteProvider>().activeRoute;
    final dest = context.read<RouteProvider>().selectedDestination;
    if (route == null || dest == null) return;

    final favProvider = context.read<FavouriteProvider>();
    if (favProvider.isSaved(
      route.origin.latitude,
      route.origin.longitude,
      dest.latitude,
      dest.longitude,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This route is already in your favourites.'),
        ),
      );
      return;
    }

    final originName =
        context.read<LocationProvider>().currentAddress?.shortName ??
            'Current Location';
    final nameController = TextEditingController(
      text: '$originName to ${dest.shortName}',
    );
    final customName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save to Favourites'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Custom Route Name (optional)',
            hintText: 'e.g. Home to College',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, nameController.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (customName == null || !mounted) return;

    final nearbyStops = context.read<MapProvider>().nearbyStops;
    final stops = nearbyStops
        .take(5)
        .toList()
        .asMap()
        .entries
        .map(
          (e) => FavouriteRouteStopModel(
            stopName: e.value.name,
            latitude: e.value.latitude,
            longitude: e.value.longitude,
            stopOrder: e.key + 1,
            osmId: e.value.osmId,
          ),
        )
        .toList(growable: false);

    final created = await favProvider.addRoute(
      FavouriteRouteModel(
        id: '',
        routeName: customName.isEmpty
            ? '$originName to ${dest.shortName}'
            : customName,
        originName: originName,
        originLatitude: route.origin.latitude,
        originLongitude: route.origin.longitude,
        destinationName: dest.shortName,
        destinationLatitude: dest.latitude,
        destinationLongitude: dest.longitude,
        distanceMeters: route.distanceMeters,
        estimatedDurationSeconds: route.durationSeconds,
        stops: stops,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created != null
              ? 'Route added to favourites successfully.'
              : (favProvider.errorMessage ??
                  'This route is already in your favourites.'),
        ),
      ),
    );
  }

  Future<void> _startActiveNavigation() async {
    final route = context.read<RouteProvider>().activeRoute;
    final dest = context.read<RouteProvider>().selectedDestination;
    if (route == null || dest == null) return;

    final originName =
        context.read<LocationProvider>().currentAddress?.shortName ??
            'Current Location';
    final lang = context.read<AppState>().languageCode;
    final navStops = context
        .read<MapProvider>()
        .nearbyStops
        .take(5)
        .toList()
        .asMap()
        .entries
        .map(
          (e) => NavigationStop(
            name: e.value.name,
            latitude: e.value.latitude,
            longitude: e.value.longitude,
            order: e.key + 1,
            osmId: e.value.osmId,
          ),
        )
        .toList(growable: false);

    context.read<NavigationProvider>().startNavigation(
      originName: originName,
      origin: route.origin,
      destinationName: dest.shortName,
      destination: dest.latLng,
      stops: navStops,
      initialDistanceMeters: route.distanceMeters,
      initialDurationSeconds: route.durationSeconds,
      languageCode: lang,
    );
    if (mounted) {
      context.push(RoutePaths.navigation);
    }
  }

  void _openStopDetailsSheet(OsmBusStopModel stop) {
    final mapProvider = context.read<MapProvider>();
    final locProvider = context.read<LocationProvider>();
    mapProvider.selectStop(stop);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      builder: (_) => BusStopDetailsSheet(
        stop: stop,
        userLocation: locProvider.currentCoordinates,
        onNavigateToStop: () => _routeToBusStop(stop),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.languageCode);
    final locProvider = context.watch<LocationProvider>();
    final mapProvider = context.watch<MapProvider>();
    final routeProvider = context.watch<RouteProvider>();
    final navProvider = context.watch<NavigationProvider>();

    final userCoords = locProvider.currentCoordinates;
    final activeRoute = routeProvider.activeRoute;
    final selectedStop = mapProvider.selectedStop;
    final navSnap = navProvider.snapshot;
    final journeyStopIds = navSnap?.stops.map((s) => s.osmId).toSet() ?? const {};
    final nextStopOsmId = navSnap?.nextStop?.osmId;

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: YatrioAppBar(
        title: AppStrings.tr('navMap', lang),
        actions: [
          IconButton(
            tooltip: mapProvider.showNearbyStops
                ? 'Hide Nearby Stops'
                : 'Show Nearby Stops',
            icon: Icon(
              mapProvider.showNearbyStops
                  ? Icons.directions_bus
                  : Icons.directions_bus_outlined,
            ),
            onPressed: mapProvider.toggleNearbyStops,
          ),
          PopupMenuButton<int>(
            tooltip: 'Stop Search Radius',
            icon: const Icon(Icons.radar),
            initialValue: mapProvider.radiusMeters,
            onSelected: (radius) => mapProvider.setRadiusMeters(
              radius,
              recenter: userCoords,
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 500, child: Text('Radius: 500 m')),
              PopupMenuItem(value: 1000, child: Text('Radius: 1 km')),
              PopupMenuItem(value: 2000, child: Text('Radius: 2 km')),
            ],
          ),
          IconButton(
            tooltip: 'Sathi Voice Assistant',
            icon: const Icon(Icons.mic),
            onPressed: () =>
                context.read<VoiceAssistantProvider>().openPanel(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!locProvider.isOnline)
            Container(
              width: double.infinity,
              color: AppColors.amberContainer,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.gutterMd,
                vertical: AppDimensions.gutterXs,
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, size: 16, color: AppColors.amber),
                  const SizedBox(width: AppDimensions.gutterXs),
                  Expanded(
                    child: Text(
                      'Offline mode: showing cached OSM tiles, stops, and routes.',
                      style: AppTextStyles.labelSm.copyWith(color: AppColors.amber),
                    ),
                  ),
                ],
              ),
            ),
          if (locProvider.locationError != null)
            Container(
              width: double.infinity,
              color: AppColors.errorContainer,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.gutterMd,
                vertical: AppDimensions.gutterXs,
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_off, size: 16, color: AppColors.coral),
                  const SizedBox(width: AppDimensions.gutterXs),
                  Expanded(
                    child: Text(
                      locProvider.locationError!,
                      style: AppTextStyles.bodySm.copyWith(color: AppColors.coral),
                    ),
                  ),
                  TextButton(
                    onPressed: locProvider.isPermissionPermanent
                        ? () => const LocationPermissionHelper().openAppSettings()
                        : _recenterOnUser,
                    child: Text(
                      locProvider.isPermissionPermanent ? 'Settings' : 'Retry',
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                TransitMapView(
                  mapController: _mapController,
                  userLocation: userCoords,
                  destination: routeProvider.selectedDestination,
                  route: activeRoute,
                  nearbyStops: mapProvider.showNearbyStops
                      ? mapProvider.nearbyStops
                      : const [],
                  journeyStopOsmIds: journeyStopIds,
                  nextUpcomingStopOsmId: nextStopOsmId,
                  selectedStop: selectedStop,
                  isOnline: locProvider.isOnline,
                  onStopTap: _openStopDetailsSheet,
                ),
                Positioned(
                  left: AppDimensions.gutterMd,
                  right: AppDimensions.gutterMd,
                  top: AppDimensions.gutterMd,
                  child: Column(
                    children: [
                      Material(
                        elevation: 3,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search city, landmark, or bus stop...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: locProvider.isSearching
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  )
                                : (_searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close),
                                        onPressed: () {
                                          _searchController.clear();
                                          locProvider.clearSearch();
                                          setState(() => _showSuggestions = false);
                                        },
                                      )
                                    : null),
                          ),
                          onChanged: (value) {
                            setState(() => _showSuggestions = value.trim().length >= 3);
                            locProvider.searchPlacesDebounced(value);
                          },
                          onSubmitted: (value) async {
                            final results = await locProvider.searchPlacesNow(value);
                            if (results.isNotEmpty && mounted) {
                              await _selectDestination(results.first);
                            }
                          },
                        ),
                      ),
                      if (_showSuggestions &&
                          (locProvider.searchResults.isNotEmpty ||
                              locProvider.searchError != null))
                        Container(
                          margin: const EdgeInsets.only(top: AppDimensions.gutterXs),
                          constraints: const BoxConstraints(maxHeight: 220),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 8),
                            ],
                          ),
                          child: locProvider.searchError != null
                              ? Padding(
                                  padding: const EdgeInsets.all(AppDimensions.gutterMd),
                                  child: Text(
                                    locProvider.searchError!,
                                    style: AppTextStyles.bodySm,
                                  ),
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  itemCount: locProvider.searchResults.length,
                                  separatorBuilder: (_, _) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final item = locProvider.searchResults[index];
                                    return ListTile(
                                      dense: true,
                                      leading: const Icon(
                                        Icons.location_on_outlined,
                                        color: AppColors.royalCobalt,
                                      ),
                                      title: Text(item.shortName),
                                      subtitle: Text(
                                        item.addressLine.isNotEmpty
                                            ? item.addressLine
                                            : item.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: item.isCached
                                          ? const Icon(Icons.offline_pin, size: 16)
                                          : null,
                                      onTap: () => _selectDestination(item),
                                    );
                                  },
                                ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  right: AppDimensions.gutterLg,
                  bottom: 184,
                  child: MapControls(
                    onZoomIn: _zoomIn,
                    onZoomOut: _zoomOut,
                    onRecenter: _recenterOnUser,
                  ),
                ),
                Positioned(
                  left: AppDimensions.gutterLg,
                  right: AppDimensions.gutterLg,
                  bottom: AppDimensions.gutterLg,
                  child: _buildBottomPanel(
                    locProvider: locProvider,
                    mapProvider: mapProvider,
                    routeProvider: routeProvider,
                    selectedStop: selectedStop,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel({
    required LocationProvider locProvider,
    required MapProvider mapProvider,
    required RouteProvider routeProvider,
    required OsmBusStopModel? selectedStop,
  }) {
    if (selectedStop != null) {
      final distText = selectedStop.distanceMeters != null
          ? Formatters.distanceMeters(selectedStop.distanceMeters!.round())
          : 'Nearby';
      return YatrioCard(
        showShadow: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(selectedStop.name, style: AppTextStyles.titleMd),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => mapProvider.selectStop(null),
                ),
              ],
            ),
            Text(
              '${selectedStop.stopCategory.replaceAll('_', ' ').toUpperCase()} • $distText',
              style: AppTextStyles.bodySm,
            ),
            if (selectedStop.routeRef != null || selectedStop.operatorName != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [
                    if (selectedStop.routeRef != null)
                      'Routes: ${selectedStop.routeRef}',
                    if (selectedStop.operatorName != null)
                      'Operator: ${selectedStop.operatorName}',
                  ].join(' • '),
                  style: AppTextStyles.labelSm,
                ),
              ),
            const SizedBox(height: AppDimensions.gutterSm),
            PrimaryButton(
              label: 'Route to Stop',
              icon: Icons.directions,
              onPressed: () => _routeToBusStop(selectedStop),
            ),
          ],
        ),
      );
    }

    final activeRoute = routeProvider.activeRoute;
    if (activeRoute != null || routeProvider.isCalculating) {
      final favProvider = context.watch<FavouriteProvider>();
      final dest = routeProvider.selectedDestination;
      final isFav = activeRoute != null &&
          dest != null &&
          favProvider.isSaved(
            activeRoute.origin.latitude,
            activeRoute.origin.longitude,
            dest.latitude,
            dest.longitude,
          );
      return YatrioCard(
        showShadow: true,
        child: routeProvider.isCalculating
            ? const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: AppDimensions.gutterMd),
                  Text('Calculating OSRM route...'),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          dest?.shortName ?? 'Active Route',
                          style: AppTextStyles.titleMd,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        key: const Key('map_save_favourite_button'),
                        tooltip: isFav ? 'Saved in Favourites' : 'Save Route',
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: AppColors.coral,
                        ),
                        onPressed: _saveCurrentRouteToFavourites,
                      ),
                      StatusChip(
                        label: activeRoute!.isCached ? 'Cached Route' : 'OSRM Live',
                        backgroundColor: activeRoute.isCached
                            ? AppColors.amberContainer
                            : AppColors.greenContainer,
                        textColor: activeRoute.isCached
                            ? AppColors.amber
                            : AppColors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.gutterXs),
                  Text(
                    '${activeRoute.distanceKm.toStringAsFixed(1)} km • ~${activeRoute.durationMinutes} min'
                    '${activeRoute.summary.isNotEmpty ? ' via ${activeRoute.summary}' : ''}',
                    style: AppTextStyles.bodySm,
                  ),
                  const SizedBox(height: AppDimensions.gutterMd),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: routeProvider.clearRoute,
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.gutterSm),
                      Expanded(
                        flex: 2,
                        child: PrimaryButton(
                          label: 'Start Navigation',
                          icon: Icons.navigation_outlined,
                          onPressed: _startActiveNavigation,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      );
    }

    final addressLabel = locProvider.currentAddress?.shortName ??
        (locProvider.currentCoordinates != null
            ? '${locProvider.currentCoordinates!.latitude.toStringAsFixed(4)}, '
                '${locProvider.currentCoordinates!.longitude.toStringAsFixed(4)}'
            : 'Location not detected yet');

    return YatrioCard(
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
                  addressLabel,
                  style: AppTextStyles.titleMd,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(
                label: '${mapProvider.nearbyStops.length} Stops',
                backgroundColor: AppColors.iceBlue,
                textColor: AppColors.royalCobalt,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.gutterXs),
          Text(
            routeProvider.routeError ??
                mapProvider.stopsError ??
                'Tap a bus stop marker or search any destination above.',
            style: AppTextStyles.bodySm,
          ),
        ],
      ),
    );
  }
}
