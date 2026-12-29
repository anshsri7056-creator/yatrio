import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../providers/voice_assistant_provider.dart';

/// Compact, responsive floating Sathi AI indicator supporting all 6 assistant states
/// without overlapping map controls or bottom navigation.
class SathiFloatingButton extends StatelessWidget {
  const SathiFloatingButton({super.key});

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceAssistantProvider>();
    final state = voice.state;

    final Color bgColor = switch (state) {
      SathiAssistantState.listening => AppColors.teal,
      SathiAssistantState.speaking => AppColors.brandAzure,
      SathiAssistantState.navigationActive => AppColors.green,
      SathiAssistantState.muted => AppColors.overlayMuted,
      SathiAssistantState.error => AppColors.coral,
      SathiAssistantState.processing => AppColors.amber,
      SathiAssistantState.idle => AppColors.royalCobalt,
    };

    final IconData icon = switch (state) {
      SathiAssistantState.listening => Icons.mic,
      SathiAssistantState.speaking => Icons.graphic_eq,
      SathiAssistantState.navigationActive => Icons.navigation_rounded,
      SathiAssistantState.muted => Icons.volume_off,
      SathiAssistantState.error => Icons.mic_off,
      SathiAssistantState.processing => Icons.sync,
      SathiAssistantState.idle => Icons.record_voice_over_rounded,
    };

    final String? compactLabel = switch (state) {
      SathiAssistantState.navigationActive => 'Sathi Active',
      SathiAssistantState.muted => 'Muted',
      SathiAssistantState.listening => 'Listening',
      SathiAssistantState.speaking => 'Speaking',
      _ => null,
    };

    return Semantics(
      label: 'Sathi AI Assistant',
      button: true,
      child: Material(
        color: bgColor,
        elevation: 5,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          key: const Key('sathi_floating_button'),
          borderRadius: BorderRadius.circular(28),
          onTap: voice.togglePanel,
          child: AnimatedContainer(
            duration: AppDimensions.stateChangeDuration,
            height: 48,
            padding: EdgeInsets.symmetric(
              horizontal: compactLabel != null ? 12 : 0,
            ),
            constraints: const BoxConstraints(minWidth: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (state == SathiAssistantState.processing)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                else
                  Icon(icon, color: AppColors.white, size: 22),
                if (compactLabel != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    compactLabel,
                    style: AppTextStyles.labelSm.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
