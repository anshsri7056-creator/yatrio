import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/routing/route_names.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/yatrio_app_bar.dart';
import '../../data/models/location_model.dart';
import '../../models/favourite_route_model.dart';
import '../../models/favourite_stop_model.dart';
import '../../models/navigation_model.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../state/app_state.dart';
import '../../state/location_provider.dart';
import '../../state/route_provider.dart';
import '../../widgets/favourite_route_card.dart';

/// Dedicated Favourite Routes screen with search, edit, delete confirmation, and Start Journey.
class FavouriteRoutesScreen extends StatefulWidget {
  const FavouriteRoutesScreen({super.key});

  @override
  State<FavouriteRoutesScreen> createState() => _FavouriteRoutesScreenState();
}

class _FavouriteRoutesScreenState extends State<FavouriteRoutesScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FavouriteProvider>().loadRoutes();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editRoute(FavouriteRouteModel route) async {
    final controller = TextEditingController(text: route.routeName);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Favourite Route'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Custom Route Name',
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
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName != null && newName.isNotEmpty && mounted) {
      await context.read<FavouriteProvider>().updateRoute(
        route.id,
        routeName: newName,
      );
    }
  }

  Future<void> _confirmDelete(FavouriteRouteModel route) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Favourite Route?'),
        content: Text('Remove "${route.routeName}" from your saved routes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<FavouriteProvider>().deleteRoute(route.id);
    }
  }

  Future<void> _startSavedRoute(FavouriteRouteModel saved) async {
    if (saved.destinationLatitude == 0 && saved.destinationLongitude == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saved route coordinates are invalid or outdated.'),
        ),
      );
      return;
    }

    final locProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final navProvider = context.read<NavigationProvider>();
    final lang = context.read<AppState>().languageCode;

    final origin = locProvider.currentCoordinates ?? saved.origin;
    final destModel = LocationModel(
      displayName: saved.destinationName,
      shortName: saved.destinationName,
      latitude: saved.destinationLatitude,
      longitude: saved.destinationLongitude,
    );

    await routeProvider.setDestinationAndCalculateRoute(
      origin: origin,
      destination: destModel,
    );
    if (!mounted) return;

    final activeRoute = routeProvider.activeRoute;
    final navStops = saved.stops
        .map(
          (s) => NavigationStop(
            name: s.stopName,
            latitude: s.latitude,
            longitude: s.longitude,
            order: s.stopOrder,
            osmId: s.osmId,
          ),
        )
        .toList(growable: false);

    navProvider.startNavigation(
      originName: saved.originName,
      origin: origin,
      destinationName: saved.destinationName,
      destination: saved.destination,
      stops: navStops,
      initialDistanceMeters:
          activeRoute?.distanceMeters ?? saved.distanceMeters,
      initialDurationSeconds:
          activeRoute?.durationSeconds ?? saved.estimatedDurationSeconds,
      languageCode: lang,
    );

    if (mounted) {
      context.push(RoutePaths.navigation);
    }
  }

  Future<void> _navigateToSavedStop(FavouriteStopModel stop) async {
    final locProvider = context.read<LocationProvider>();
    final routeProvider = context.read<RouteProvider>();
    final navProvider = context.read<NavigationProvider>();
    final lang = context.read<AppState>().languageCode;

    final origin =
        locProvider.currentCoordinates ?? await locProvider.detectCurrentLocation();
    if (!mounted || origin == null) return;

    final dest = LocationModel(
      displayName: stop.stopName,
      shortName: stop.stopName,
      latitude: stop.latitude,
      longitude: stop.longitude,
      osmType: stop.osmType,
      osmId: stop.osmId,
    );
    await routeProvider.setDestinationAndCalculateRoute(
      origin: origin,
      destination: dest,
    );
    if (!mounted) return;
    final active = routeProvider.activeRoute;
    navProvider.startNavigation(
      originName: locProvider.currentAddress?.shortName ?? 'Current Location',
      origin: origin,
      destinationName: stop.stopName,
      destination: stop.latLng,
      stops: [
        NavigationStop(
          name: stop.stopName,
          latitude: stop.latitude,
          longitude: stop.longitude,
          order: 1,
          osmId: stop.osmId,
        ),
      ],
      initialDistanceMeters: active?.distanceMeters ?? 0,
      initialDurationSeconds: active?.durationSeconds ?? 0,
      languageCode: lang,
    );
    context.push(RoutePaths.navigation);
  }

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavouriteProvider>();
    final routes = favProvider.filteredRoutes;
    final stops = favProvider.stops;

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      appBar: const YatrioAppBar(
        title: 'Favourite Routes',
        showBackButton: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.gutterLg,
              AppDimensions.gutterMd,
              AppDimensions.gutterLg,
              AppDimensions.gutterSm,
            ),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.route),
                  label: Text('Routes (${routes.length})'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.directions_bus),
                  label: Text('Bus Stops (${stops.length})'),
                ),
              ],
              selected: {_selectedTab},
              onSelectionChanged: (sel) =>
                  setState(() => _selectedTab = sel.first),
            ),
          ),
          if (_selectedTab == 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.gutterLg,
                vertical: AppDimensions.gutterSm,
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search saved routes by name or destination...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            favProvider.setSearchQuery('');
                          },
                        )
                      : null,
                ),
                onChanged: favProvider.setSearchQuery,
              ),
            ),
          Expanded(
            child: favProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _selectedTab == 0
                    ? (routes.isEmpty
                        ? const EmptyState(
                            icon: Icons.favorite_border,
                            title: 'No favourite routes yet',
                            subtitle:
                                'Tap the heart icon on any calculated route to save it here for quick one-tap navigation.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppDimensions.gutterLg,
                              0,
                              AppDimensions.gutterLg,
                              AppDimensions.gutterXl,
                            ),
                            itemCount: routes.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppDimensions.gutterMd),
                            itemBuilder: (context, index) {
                              final item = routes[index];
                              return FavouriteRouteCard(
                                route: item,
                                onStartJourney: () => _startSavedRoute(item),
                                onEdit: () => _editRoute(item),
                                onRemove: () => _confirmDelete(item),
                              );
                            },
                          ))
                    : (stops.isEmpty
                        ? const EmptyState(
                            icon: Icons.directions_bus_outlined,
                            title: 'No favourite bus stops yet',
                            subtitle:
                                'Tap any bus stop on the map and tap the heart icon to save it here.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(AppDimensions.gutterLg),
                            itemCount: stops.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppDimensions.gutterSm),
                            itemBuilder: (context, index) {
                              final stop = stops[index];
                              return Card(
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.directions_bus,
                                    color: AppColors.royalCobalt,
                                  ),
                                  title: Text(stop.stopName),
                                  subtitle: Text(
                                    stop.stopCategory.replaceAll('_', ' '),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Navigate to Stop',
                                        icon: const Icon(
                                          Icons.navigation_outlined,
                                          color: AppColors.royalCobalt,
                                        ),
                                        onPressed: () =>
                                            _navigateToSavedStop(stop),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove Stop',
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: AppColors.coral,
                                        ),
                                        onPressed: () =>
                                            favProvider.deleteStop(stop.id),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          )),
          ),
        ],
      ),
    );
  }
}
