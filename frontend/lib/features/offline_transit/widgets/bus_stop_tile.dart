import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../models/stop_model.dart';

class OfflineBusStopTile extends StatelessWidget {
  const OfflineBusStopTile({
    super.key,
    required this.stop,
    required this.onTap,
  });

  final GtfsStopModel stop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: AppColors.iceBlue,
        child: Icon(Icons.directions_bus, color: AppColors.royalCobalt, size: 20),
      ),
      title: Text(stop.stopName, style: AppTextStyles.titleSm),
      subtitle: stop.stopCode.isNotEmpty
          ? Text('Stop Code: ${stop.stopCode}', style: AppTextStyles.bodySm)
          : null,
      trailing: stop.distanceMeters != null
          ? Text(
              Formatters.distanceMeters(stop.distanceMeters!.round()),
              style: AppTextStyles.monoMd.copyWith(color: AppColors.royalCobalt),
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
