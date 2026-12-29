import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Distinct simulated bus marker shown in Demo Navigation Mode.
/// Always labeled "DEMO" so simulated positions are never mistaken for live GPS.
class DemoBusMarker extends StatelessWidget {
  const DemoBusMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: AppColors.deepNavy,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'DEMO',
            style: AppTextStyles.labelSm.copyWith(
              color: AppColors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.royalCobalt,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.directions_bus_rounded,
            color: AppColors.white,
            size: 20,
          ),
        ),
      ],
    );
  }
}
