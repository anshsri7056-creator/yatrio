import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../models/navigation_model.dart';

/// Displays Sathi's latest spoken navigation announcement during an active trip.
class NavigationAnnouncementBanner extends StatelessWidget {
  const NavigationAnnouncementBanner({
    super.key,
    required this.announcement,
    required this.isMuted,
    required this.onToggleMute,
  });

  final NavigationAnnouncement announcement;
  final bool isMuted;
  final VoidCallback onToggleMute;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.gutterMd,
        vertical: AppDimensions.gutterSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.deepNavy,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.record_voice_over, color: AppColors.teal, size: 20),
          const SizedBox(width: AppDimensions.gutterSm),
          Expanded(
            child: Text(
              announcement.message,
              style: AppTextStyles.bodySm.copyWith(color: AppColors.white),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: isMuted ? 'Unmute Sathi' : 'Mute Sathi',
            icon: Icon(
              isMuted ? Icons.volume_off : Icons.volume_up,
              color: AppColors.white,
              size: 20,
            ),
            onPressed: onToggleMute,
          ),
        ],
      ),
    );
  }
}
