import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart' hide NavigationMode;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/yatrio_card.dart';
import '../../data/models/location_model.dart';
import '../../data/models/route_model.dart';
import '../../features/map/presentation/widgets/map_controls.dart';
import '../../features/map/presentation/widgets/transit_map_view.dart';
import '../../features/navigation/widgets/bus_stop_marker.dart';
import '../../features/navigation/widgets/stop_information_sheet.dart';
import '../../models/navigation_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/voice_assistant_provider.dart';
import '../../state/location_provider.dart';
import '../../state/map_provider.dart';
import '../../state/route_provider.dart';
import '../../widgets/navigation_announcement.dart';

/// Active GPS-guided navigation screen with Sathi voice announcements and live map updates.
class ActiveNavigationScreen extends StatefulWidget {
  const ActiveNavigationScreen({super.key});

  @override
  State<ActiveNavigationScreen> createState() => _ActiveNavigationScreenState();
}

class _ActiveNavigationScreenState extends State<ActiveNavigationScreen>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();
  dynamic _lastEvaluatedCoords;
  int? _selectedJourneyStopIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mapController.dispose();
    super.dispose();
  }

  void _zoomIn() {
    try {
      final cam = _mapController.camera;
      _mapController.move(cam.center, (cam.zoom + 1).clamp(3.0, 18.5));
    } catch (_) {}
  }

  void _zoomOut() {
    try {
      final cam = _mapController.camera;
      _mapController.move(cam.center, (cam.zoom - 1).clamp(3.0, 18.5));
    } catch (_) {}
  }

  Future<void> _recenter() async {
    final navProvider = context.read<NavigationProvider>();
    if (navProvider.mode == NavigationMode.demo && navProvider.activePosition != null) {
      try {
        _mapController.move(navProvider.activePosition!, 15.5);
      } catch (_) {}
      return;
    }
    final coords = await context.read<LocationProvider>().detectCurrentLocation();
    if (!mounted || coords == null) return;
    try {
      _mapController.move(coords, 15.5);
    } catch (_) {}
  }

  void _openStopInfoSheet(
    BuildContext context,
    NavigationStop stop,
    int index,
    ActiveNavigationSnapshot snap,
  ) {
    setState(() => _selectedJourneyStopIndex = index);
    final nextIdx = (snap.currentStopIndex + 1).clamp(0, snap.stops.length - 1);
    final visualState = index < snap.currentStopIndex
        ? JourneyStopVisualState.completed
        : (index == snap.currentStopIndex
            ? JourneyStopVisualState.current
            : (index == nextIdx
                ? JourneyStopVisualState.next
                : JourneyStopVisualState.upcoming));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StopInformationSheet(
        stop: stop,
        sequenceNumber: index + 1,
        totalStops: snap.stops.length,
        visualState: visualState,
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _selectedJourneyStopIndex = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final locProvider = context.watch<LocationProvider>();
    final mapProvider = context.watch<MapProvider>();
    final routeProvider = context.watch<RouteProvider>();
    final navProvider = context.watch<NavigationProvider>();
    final voiceProvider = context.watch<VoiceAssistantProvider>();

    final snap = navProvider.snapshot;
    final route = routeProvider.activeRoute ??
        (navProvider.routePolyline.isNotEmpty && snap != null
            ? OsmRouteModel(
                origin: snap.origin,
                destination: snap.destination,
                polylinePoints: navProvider.routePolyline,
                distanceMeters: snap.remainingDistanceMeters,
                durationSeconds: snap.estimatedRemainingSeconds,
                summary: 'GTFS Route Shape',
              )
            : null);
    final dest = routeProvider.selectedDestination ??
        (snap != null
            ? LocationModel(
                displayName: snap.destinationName,
                shortName: snap.destinationName,
                latitude: snap.destination.latitude,
                longitude: snap.destination.longitude,
              )
            : null);

    final userCoords = locProvider.currentCoordinates;
    if (navProvider.mode == NavigationMode.live &&
        userCoords != null &&
        navProvider.isActive &&
        userCoords != _lastEvaluatedCoords) {
      _lastEvaluatedCoords = userCoords;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          navProvider.onLocationUpdate(userCoords);
        }
      });
    }

    final displayPosition = navProvider.activePosition ?? userCoords;
    final nextStopName = snap?.nextStop?.name ?? dest?.shortName ?? 'Destination';
    final nextStopDist = snap != null
        ? Formatters.distanceMeters(snap.distanceToNextStopMeters.round())
        : (route != null ? '${route.distanceKm.toStringAsFixed(1)} km' : '--');
    final remainingKm = snap != null
        ? (snap.remainingDistanceMeters / 1000).toStringAsFixed(1)
        : (route != null ? route.distanceKm.toStringAsFixed(1) : '--');
    final remainingMin = snap != null
        ? (snap.estimatedRemainingSeconds / 60).ceil()
        : (route?.durationMinutes ?? 0);

    final isDemoMode = navProvider.mode == NavigationMode.demo;
    final currentStop = (snap != null &&
            snap.stops.isNotEmpty &&
            snap.currentStopIndex >= 0 &&
            snap.currentStopIndex < snap.stops.length)
        ? snap.stops[snap.currentStopIndex]
        : null;
    final prevStop = (snap != null &&
            snap.stops.isNotEmpty &&
            snap.currentStopIndex > 0)
        ? snap.stops[snap.currentStopIndex - 1]
        : null;

    return Scaffold(
      backgroundColor: AppColors.mistSurface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          TransitMapView(
            mapController: _mapController,
            userLocation: userCoords,
            simulatedBusLocation: isDemoMode ? displayPosition : null,
            isDemoMode: isDemoMode,
            destination: dest,
            route: route,
            nearbyStops: mapProvider.nearbyStops,
            journeyStops: snap?.stops ?? const [],
            currentStopIndex: snap?.currentStopIndex ?? 0,
            selectedJourneyStopIndex: _selectedJourneyStopIndex,
            onJourneyStopTap: snap == null
                ? null
                : (stop, idx) => _openStopInfoSheet(context, stop, idx, snap),
            selectedStop: mapProvider.selectedStop,
            isOnline: locProvider.isOnline,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.gutterLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  YatrioCard(
                    showShadow: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => context.pop(),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Next: $nextStopName',
                                    style: AppTextStyles.titleMd,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '$nextStopDist away • $remainingKm km left'
                                    '${remainingMin > 0 ? ' (~$remainingMin min)' : ''}',
                                    style: AppTextStyles.bodySm,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: voiceProvider.isMuted ? 'Unmute' : 'Mute',
                              icon: Icon(
                                voiceProvider.isMuted
                                    ? Icons.volume_off
                                    : Icons.volume_up,
                                color: AppColors.royalCobalt,
                              ),
                              onPressed: voiceProvider.toggleMute,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.gutterXs),
                        Row(
                          children: [
                            Expanded(
                              child: SegmentedButton<NavigationMode>(
                                key: const Key('navigation_mode_selector'),
                                segments: const [
                                  ButtonSegment(
                                    value: NavigationMode.live,
                                    label: Text('Live GPS'),
                                    icon: Icon(Icons.gps_fixed, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: NavigationMode.demo,
                                    label: Text('Demo (Manual)'),
                                    icon: Icon(Icons.touch_app, size: 16),
                                  ),
                                ],
                                selected: {navProvider.mode},
                                onSelectionChanged: (selection) async {
                                  final chosen = selection.first;
                                  await navProvider.setMode(chosen);
                                  final pos = navProvider.activePosition;
                                  if (pos != null && mounted) {
                                    try {
                                      _mapController.move(pos, 15.5);
                                    } catch (_) {}
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        if (isDemoMode && snap != null) ...[
                          const SizedBox(height: AppDimensions.gutterXs),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.iceBlue,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'DEMO MODE • Simulated Bus',
                                  style: AppTextStyles.labelSm.copyWith(
                                    color: AppColors.royalCobalt,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${(navProvider.demoProgressFraction * 100).round()}%',
                                style: AppTextStyles.labelSm.copyWith(
                                  color: AppColors.royalCobalt,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: navProvider.demoProgressFraction,
                            backgroundColor: AppColors.mistSurface,
                            color: AppColors.royalCobalt,
                            minHeight: 5,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          if (prevStop != null || currentStop != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${prevStop != null ? 'Prev: ${prevStop.name} • ' : ''}Now: ${currentStop?.name ?? '--'}',
                              style: AppTextStyles.bodySm,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                        if (!isDemoMode && snap != null) ...[
                          const SizedBox(height: AppDimensions.gutterXs),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              snap.filteredAccuracyMeters != null
                                  ? 'GPS Filtered (±${snap.filteredAccuracyMeters!.round()}m) • Rejected noisy fixes: ${snap.rejectedFixCount}'
                                  : 'GPS Noise Filter active • Rejected fixes: ${snap.rejectedFixCount}',
                              style: AppTextStyles.bodySm.copyWith(
                                color: AppColors.teal,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (snap?.lastAnnouncement != null) ...[
                    const SizedBox(height: AppDimensions.gutterSm),
                    NavigationAnnouncementBanner(
                      announcement: snap!.lastAnnouncement!,
                      isMuted: voiceProvider.isMuted,
                      onToggleMute: voiceProvider.toggleMute,
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            right: AppDimensions.gutterLg,
            bottom: isDemoMode ? 316 : 156,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDemoMode && snap != null) ...[
                    YatrioCard(
                      key: const Key('demo_manual_controls'),
                      showShadow: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              OutlinedButton.icon(
                                key: const Key('demo_prev_stop_btn'),
                                onPressed: snap.currentStopIndex > 0
                                    ? () async {
                                        await navProvider.demoPreviousStop();
                                        final p = navProvider.activePosition;
                                        if (p != null && mounted) {
                                          try {
                                            _mapController.move(p, 15.5);
                                          } catch (_) {}
                                        }
                                      }
                                    : null,
                                icon: const Icon(Icons.skip_previous, size: 18),
                                label: const Text('Prev Stop'),
                              ),
                              const SizedBox(width: AppDimensions.gutterXs),
                              Expanded(
                                child: Text(
                                  'Stop ${snap.stops.isEmpty ? 0 : snap.currentStopIndex + 1}/${snap.stops.length}',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.titleSm,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.gutterXs),
                              FilledButton.icon(
                                key: const Key('demo_next_stop_btn'),
                                onPressed: snap.currentStopIndex < snap.stops.length - 1
                                    ? () async {
                                        await navProvider.demoNextStop();
                                        final p = navProvider.activePosition;
                                        if (p != null && mounted) {
                                          try {
                                            _mapController.move(p, 15.5);
                                          } catch (_) {}
                                        }
                                      }
                                    : null,
                                icon: const Icon(Icons.skip_next, size: 18),
                                label: const Text('Next Stop'),
                              ),
                            ],
                          ),
                          if (snap.totalPolylinePoints > 1) ...[
                            Row(
                              children: [
                                IconButton(
                                  key: const Key('demo_prev_point_btn'),
                                  tooltip: 'Previous Route Point',
                                  icon: const Icon(Icons.chevron_left),
                                  onPressed: snap.currentPolylineIndex > 0
                                      ? () => navProvider.demoStepPolyline(-1)
                                      : null,
                                ),
                                Expanded(
                                  child: Slider(
                                    value: snap.currentPolylineIndex
                                        .toDouble()
                                        .clamp(0, (snap.totalPolylinePoints - 1).toDouble()),
                                    min: 0,
                                    max: (snap.totalPolylinePoints - 1).toDouble(),
                                    divisions: snap.totalPolylinePoints - 1,
                                    onChanged: (v) async {
                                      await navProvider.demoJumpToPolylineIndex(v.round());
                                      final p = navProvider.activePosition;
                                      if (p != null && mounted) {
                                        try {
                                          _mapController.move(p, 15.5);
                                        } catch (_) {}
                                      }
                                    },
                                  ),
                                ),
                                IconButton(
                                  key: const Key('demo_next_point_btn'),
                                  tooltip: 'Next Route Point',
                                  icon: const Icon(Icons.chevron_right),
                                  onPressed: snap.currentPolylineIndex < snap.totalPolylinePoints - 1
                                      ? () => navProvider.demoStepPolyline(1)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                          if (snap.stops.isNotEmpty)
                            SizedBox(
                              height: 36,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: snap.stops.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: AppDimensions.gutterXs),
                                itemBuilder: (_, i) {
                                  final st = snap.stops[i];
                                  return ChoiceChip(
                                    label: Text(st.name),
                                    selected: i == snap.currentStopIndex,
                                    onSelected: (_) async {
                                      await navProvider.demoJumpToStop(i);
                                      final p = navProvider.activePosition;
                                      if (p != null && mounted) {
                                        try {
                                          _mapController.move(p, 15.5);
                                        } catch (_) {}
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.gutterSm),
                  ],
                  YatrioCard(
                    showShadow: true,
                    child: Row(
                      children: [
                        IconButton(
                          key: const Key('demo_play_pause_btn'),
                          tooltip: isDemoMode
                              ? (navProvider.isDemoPlaying ? 'Pause Demo' : 'Play Demo')
                              : (navProvider.isPaused ? 'Resume' : 'Pause'),
                          icon: Icon(
                            isDemoMode
                                ? (navProvider.isDemoPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_filled)
                                : (navProvider.isPaused ? Icons.play_arrow : Icons.pause),
                            color: AppColors.royalCobalt,
                          ),
                          onPressed: isDemoMode
                              ? navProvider.toggleDemoPlayback
                              : (navProvider.isPaused
                                  ? navProvider.resume
                                  : navProvider.pause),
                        ),
                        if (isDemoMode)
                          IconButton(
                            key: const Key('demo_reset_btn'),
                            tooltip: 'Reset Demo',
                            icon: const Icon(
                              Icons.replay_rounded,
                              color: AppColors.secondaryText,
                            ),
                            onPressed: () async {
                              await navProvider.resetDemo();
                              final p = navProvider.activePosition;
                              if (p != null && mounted) {
                                try {
                                  _mapController.move(p, 15.5);
                                } catch (_) {}
                              }
                            },
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                dest?.shortName ?? snap?.destinationName ?? 'Active Trip',
                                style: AppTextStyles.titleSm,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                isDemoMode
                                    ? 'Manual Demo Mode (tap stops or step)'
                                    : (locProvider.currentAddress?.shortName ??
                                        'Live GPS tracking active'),
                                style: AppTextStyles.bodySm,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: AppColors.coral),
                          onPressed: () async {
                            await navProvider.endNavigation();
                            routeProvider.clearRoute();
                            if (context.mounted) context.pop();
                          },
                          child: const Text('End Journey'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
