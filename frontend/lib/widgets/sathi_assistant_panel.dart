import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../providers/voice_assistant_provider.dart';

/// Compact, responsive Sathi control panel sized via LayoutBuilder so it never
/// overflows on small Android viewports.
class SathiAssistantPanel extends StatelessWidget {
  const SathiAssistantPanel({super.key});

  String _stateLabel(SathiAssistantState state) {
    return switch (state) {
      SathiAssistantState.idle => 'Ready',
      SathiAssistantState.listening => 'Listening...',
      SathiAssistantState.processing => 'Processing...',
      SathiAssistantState.speaking => 'Speaking',
      SathiAssistantState.navigationActive => 'Guiding',
      SathiAssistantState.muted => 'Muted',
      SathiAssistantState.error => 'Mic Error',
    };
  }

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceAssistantProvider>();
    if (!voice.isPanelOpen) return const SizedBox.shrink();

    final isListening = voice.state == SathiAssistantState.listening;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = (constraints.maxWidth - 32).clamp(220.0, 320.0);
        final maxH = (constraints.maxHeight * 0.44).clamp(160.0, 300.0);

        return Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          color: AppColors.deepNavy,
          child: ConstrainedBox(
            key: const Key('sathi_assistant_panel'),
            constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.gutterMd),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.record_voice_over,
                        color: AppColors.teal,
                        size: 18,
                      ),
                      const SizedBox(width: AppDimensions.gutterXs),
                      Expanded(
                        child: Text(
                          'Sathi • ${_stateLabel(voice.state)}',
                          style: AppTextStyles.titleSm.copyWith(
                            color: AppColors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        key: const Key('sathi_panel_mute_button'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          voice.isMuted ? Icons.volume_off : Icons.volume_up,
                          color: AppColors.white,
                          size: 18,
                        ),
                        onPressed: voice.toggleMute,
                      ),
                      IconButton(
                        key: const Key('sathi_panel_close_button'),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.white,
                          size: 18,
                        ),
                        onPressed: voice.closePanel,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.gutterXs),
                  Container(
                    padding: const EdgeInsets.all(AppDimensions.gutterSm),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                    ),
                    child: Text(
                      voice.errorMessage ?? voice.lastResponse,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySm.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.gutterSm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _QuickCmdChip(
                        label: 'Where am I?',
                        onTap: () => voice.handleVoiceCommand(
                          'Hey Sathi, where am I?',
                        ),
                      ),
                      _QuickCmdChip(
                        label: 'Next stop?',
                        onTap: () => voice.handleVoiceCommand(
                          "What's my next bus stop?",
                        ),
                      ),
                      _QuickCmdChip(
                        label: 'Nearby stops',
                        onTap: () => voice.handleVoiceCommand(
                          'Show nearby bus stops.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.gutterSm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            voice.handleVoiceCommand('Repeat the last instruction.'),
                        icon: const Icon(
                          Icons.replay,
                          color: AppColors.white,
                          size: 16,
                        ),
                        label: Text(
                          'Repeat',
                          style: AppTextStyles.labelSm.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('sathi_panel_mic_button'),
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              isListening ? AppColors.coral : AppColors.teal,
                        ),
                        onPressed: isListening
                            ? voice.stopListening
                            : voice.startListening,
                        icon: Icon(
                          isListening ? Icons.stop : Icons.mic,
                          size: 18,
                        ),
                        label: Text(isListening ? 'Stop' : 'Speak'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickCmdChip extends StatelessWidget {
  const _QuickCmdChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      visualDensity: VisualDensity.compact,
      label: Text(
        label,
        style: AppTextStyles.labelSm.copyWith(color: AppColors.deepNavy),
      ),
      backgroundColor: AppColors.iceBlue,
      onPressed: onTap,
    );
  }
}
