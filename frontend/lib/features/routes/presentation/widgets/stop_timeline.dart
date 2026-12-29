import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Vertical stop timeline matching the Stitch Bus Details Route tab.
class StopTimeline extends StatelessWidget {
  const StopTimeline({super.key, required this.stopNames});

  final List<String> stopNames;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(stopNames.length, (index) {
        final isFirst = index == 0;
        final isLast = index == stopNames.length - 1;
        final isEndpoint = isFirst || isLast;
        final stopName = stopNames[index];

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    if (!isFirst)
                      Container(
                        width: 2,
                        height: 6,
                        color: AppColors.royalCobalt,
                      )
                    else
                      const SizedBox(height: 6),
                    Container(
                      width: isEndpoint ? 14 : 12,
                      height: isEndpoint ? 14 : 12,
                      decoration: BoxDecoration(
                        color: isEndpoint
                            ? AppColors.royalCobalt
                            : AppColors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.royalCobalt,
                          width: 2,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: AppColors.royalCobalt,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.gutterMd),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: isLast ? 0 : AppDimensions.gutterXl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stopName,
                        style: isEndpoint
                            ? AppTextStyles.titleMd
                            : AppTextStyles.bodyLg,
                      ),
                      if (isFirst)
                        Text(
                          '(Your Boarding Stop)',
                          style: AppTextStyles.bodySm,
                        ),
                      if (isLast)
                        Text('(Destination)', style: AppTextStyles.bodySm),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
