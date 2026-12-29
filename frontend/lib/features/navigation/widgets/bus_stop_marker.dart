import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/navigation_model.dart';

enum JourneyStopVisualState {
  completed,
  current,
  next,
  upcoming,
}

/// Map marker widget for a GTFS journey bus stop with distinct visual states
/// and non-overlapping compact labels for current/next stops.
class BusStopMarker extends StatelessWidget {
  const BusStopMarker({
    super.key,
    required this.stop,
    required this.sequenceNumber,
    required this.visualState,
    this.isSelected = false,
    this.onTap,
  });

  final NavigationStop stop;
  final int sequenceNumber;
  final JourneyStopVisualState visualState;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color fillColor = switch (visualState) {
      JourneyStopVisualState.completed => AppColors.green,
      JourneyStopVisualState.current => AppColors.royalCobalt,
      JourneyStopVisualState.next => AppColors.amber,
      JourneyStopVisualState.upcoming => AppColors.white,
    };

    final Color fgColor = switch (visualState) {
      JourneyStopVisualState.upcoming => AppColors.royalCobalt,
      _ => AppColors.white,
    };

    final Color borderColor = isSelected
        ? AppColors.coral
        : (visualState == JourneyStopVisualState.upcoming
            ? AppColors.royalCobalt
            : AppColors.white);

    final double circleSize = switch (visualState) {
      JourneyStopVisualState.next => 34,
      JourneyStopVisualState.current => 32,
      JourneyStopVisualState.completed => 24,
      JourneyStopVisualState.upcoming => 26,
    };

    final bool showLabel = visualState == JourneyStopVisualState.next ||
        visualState == JourneyStopVisualState.current ||
        isSelected;

    return GestureDetector(
      onTap: onTap,
      child: Tooltip(
        message: 'Stop $sequenceNumber: ${stop.name}',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showLabel)
              Container(
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                constraints: const BoxConstraints(maxWidth: 132),
                decoration: BoxDecoration(
                  color: visualState == JourneyStopVisualState.next
                      ? AppColors.amber
                      : AppColors.deepNavy,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  visualState == JourneyStopVisualState.next
                      ? 'Next: ${stop.name}'
                      : stop.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSm.copyWith(
                    color: AppColors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Container(
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                color: fillColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: borderColor,
                  width: isSelected || visualState == JourneyStopVisualState.next
                      ? 2.5
                      : 2.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: visualState == JourneyStopVisualState.completed
                  ? Icon(Icons.check, size: 14, color: fgColor)
                  : Text(
                      '$sequenceNumber',
                      style: AppTextStyles.labelSm.copyWith(
                        color: fgColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
