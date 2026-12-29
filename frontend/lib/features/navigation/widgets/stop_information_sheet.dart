import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/navigation_model.dart';
import '../../offline_transit/repositories/stop_repository.dart';
import 'bus_stop_marker.dart';

/// Bottom sheet opened when tapping a bus stop marker during navigation.
/// Displays stop sequence, journey status, and real GTFS routes serving the stop.
class StopInformationSheet extends StatefulWidget {
  const StopInformationSheet({
    super.key,
    required this.stop,
    required this.sequenceNumber,
    required this.totalStops,
    required this.visualState,
    this.stopRepository,
  });

  final NavigationStop stop;
  final int sequenceNumber;
  final int totalStops;
  final JourneyStopVisualState visualState;
  final GtfsStopRepository? stopRepository;

  @override
  State<StopInformationSheet> createState() => _StopInformationSheetState();
}

class _StopInformationSheetState extends State<StopInformationSheet> {
  late final GtfsStopRepository _stopRepo;
  List<GtfsStopRouteInfo> _routes = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _stopRepo = widget.stopRepository ?? GtfsStopRepository(dbHelper: DatabaseHelper());
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    final routes = await _stopRepo.getRoutesServingStop(widget.stop.name);
    if (!mounted) return;
    setState(() {
      _routes = routes;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusBg, statusFg) = switch (widget.visualState) {
      JourneyStopVisualState.completed => (
          'Completed Stop',
          AppColors.iceBlue,
          AppColors.green,
        ),
      JourneyStopVisualState.current => (
          'Current Stop',
          AppColors.iceBlue,
          AppColors.royalCobalt,
        ),
      JourneyStopVisualState.next => (
          'Next Upcoming Stop',
          const Color(0xFFFFF3E0),
          AppColors.amber,
        ),
      JourneyStopVisualState.upcoming => (
          'Later Stop',
          AppColors.mistSurface,
          AppColors.secondaryText,
        ),
    };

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
            Text(widget.stop.name, style: AppTextStyles.titleLg),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusChip(
                  label: statusLabel,
                  backgroundColor: statusBg,
                  textColor: statusFg,
                ),
                StatusChip(
                  label: 'Stop ${widget.sequenceNumber} of ${widget.totalStops}',
                  backgroundColor: AppColors.mistSurface,
                  textColor: AppColors.deepNavy,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.gutterMd),
            Text('Buses serving this stop', style: AppTextStyles.titleSm),
            const SizedBox(height: AppDimensions.gutterXs),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppDimensions.gutterMd),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (_routes.isEmpty)
              Text(
                'No additional GTFS route schedules found for this stop.',
                style: AppTextStyles.bodySm,
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _routes.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = _routes[i];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.royalCobalt,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          r.routeShortName,
                          style: AppTextStyles.labelSm.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(
                        r.routeLongName.isNotEmpty ? r.routeLongName : 'Delhi Transit Route',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySm,
                      ),
                      trailing: r.nextDepartureTime != null && r.nextDepartureTime!.isNotEmpty
                          ? Text(
                              r.nextDepartureTime!,
                              style: AppTextStyles.labelSm.copyWith(
                                color: AppColors.secondaryText,
                              ),
                            )
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
