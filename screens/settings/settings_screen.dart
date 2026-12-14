import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/app_state.dart';
import '../../providers/tts_provider.dart';
import '../../services/speech_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _ttsChecked = false;
  bool _ttsAvailable = false;
  String? _ttsVoiceName;
  bool _micChecked = false;
  bool _micAvailable = false;

  Future<void> _checkTts() async {
    final tts = context.read<TtsProvider>();
    await tts.initialize();
    setState(() {
      _ttsChecked = true;
      _ttsAvailable = tts.isAvailable;
      _ttsVoiceName = tts.selectedVoiceName;
    });
  }

  Future<void> _testTts() async {
    final tts = context.read<TtsProvider>();
    await tts.speak('こんにちは');
  }

  Future<void> _checkMic() async {
    final speech = SpeechService();
    bool available = false;
    try {
      available = await speech.checkAvailability();
    } catch (_) {}
    setState(() {
      _micChecked = true;
      _micAvailable = available;
    });
    speech.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkTts();
      _checkMic();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.paddingLg),
        children: [
          // Daily Goal
          const _SectionHeader(title: '🎯 Learning'),
          _SettingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Goal',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Words to study per day',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: AppConstants.dailyGoalOptions.map((goal) {
                    final isSelected = state.userProgress.dailyGoal == goal;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => state.setDailyGoal(goal),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$goal',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Audio
          const _SectionHeader(title: '🔊 Audio'),
          _SettingCard(
            child: Column(
              children: [
                _ToggleRow(
                  label: 'Sound Effects',
                  subtitle: 'Play audio during lessons',
                  value: state.soundEnabled,
                  onChanged: state.setSoundEnabled,
                ),
                const Divider(height: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Speech Speed',
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${state.speechRate.toStringAsFixed(1)}x',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: state.speechRate,
                      min: 0.3,
                      max: 1.0,
                      divisions: 7,
                      activeColor: AppColors.primary,
                      onChanged: state.setSpeechRate,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Slow',
                            style: GoogleFonts.nunito(
                                fontSize: 12, color: AppColors.textHint)),
                        Text('Normal',
                            style: GoogleFonts.nunito(
                                fontSize: 12, color: AppColors.textHint)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Voice & Microphone Diagnostic
          const _SectionHeader(title: '🎙️ Voice & Speech'),
          _SettingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TTS Status
                Row(
                  children: [
                    Icon(
                      _ttsChecked
                          ? (_ttsAvailable ? Icons.check_circle_rounded : Icons.warning_rounded)
                          : Icons.hourglass_empty_rounded,
                      color: _ttsChecked
                          ? (_ttsAvailable ? AppColors.green : AppColors.primary)
                          : AppColors.textHint,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Japanese TTS Voice',
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _ttsChecked
                                ? (_ttsAvailable
                                    ? 'Voice: ${_ttsVoiceName ?? "System default"}'
                                    : 'No Japanese voice found!')
                                : 'Checking...',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: _ttsChecked && !_ttsAvailable
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _testTts,
                      icon: const Icon(Icons.volume_up_rounded, size: 16),
                      label: const Text('Test'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondaryLight,
                        foregroundColor: AppColors.secondary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        textStyle: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_ttsChecked && !_ttsAvailable) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3CD),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFFD93D)),
                    ),
                    child: Text(
                      '💡 To get authentic Japanese pronunciation:\n'
                      '• Android: Settings → System → Language → Text-to-Speech → Install Japanese voice\n'
                      '• iOS: Settings → Accessibility → Spoken Content → Voices → Japanese',
                      style: GoogleFonts.nunito(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ),
                ],

                const Divider(height: 24),

                // Mic Status
                Row(
                  children: [
                    Icon(
                      _micChecked
                          ? (_micAvailable ? Icons.check_circle_rounded : Icons.warning_rounded)
                          : Icons.hourglass_empty_rounded,
                      color: _micChecked
                          ? (_micAvailable ? AppColors.green : AppColors.primary)
                          : AppColors.textHint,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Microphone (Speech Recognition)',
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _micChecked
                                ? (_micAvailable ? 'Ready for speaking practice' : 'Permission needed')
                                : 'Checking...',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: _micChecked && !_micAvailable
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_micChecked && !_micAvailable)
                      ElevatedButton(
                        onPressed: _checkMic,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text('Grant', style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Appearance
          const _SectionHeader(title: '🎨 Appearance'),
          _SettingCard(
            child: Column(
              children: [
                _ToggleRow(
                  label: 'Animations',
                  subtitle: 'Enable UI animations',
                  value: state.animationsEnabled,
                  onChanged: state.setAnimationsEnabled,
                ),
                const Divider(height: 24),
                _ToggleRow(
                  label: 'Dark Mode',
                  subtitle: 'Switch to dark theme',
                  value: state.darkMode,
                  onChanged: state.setDarkMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // About
          const _SectionHeader(title: 'ℹ️ About'),
          const _SettingCard(
            child: Column(
              children: [
                _InfoRow(label: 'App', value: 'Nihongo Quest'),
                Divider(height: 20),
                _InfoRow(label: 'Version', value: '1.0.0'),
                Divider(height: 20),
                _InfoRow(label: 'Vocabulary', value: 'N5 Level'),
                Divider(height: 20),
                _InfoRow(label: 'Works Offline', value: '✅ Yes'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Danger zone
          const _SectionHeader(title: '⚠️ Data'),
          _SettingCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reset All Progress',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Delete all XP, streaks, lessons and vocabulary progress',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _showResetDialog(context, state),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'RESET PROGRESS',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showResetDialog(BuildContext context, AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        ),
        title: Text(
          'Reset all progress?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'This will permanently delete:\n\n'
          '• XP & Level\n'
          '• Streak\n'
          '• All lesson progress\n'
          '• Vocabulary progress\n'
          '• Review history\n\n'
          'This cannot be undone.',
          style: GoogleFonts.nunito(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'CANCEL',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await state.resetAllProgress();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Progress reset successfully',
                      style: GoogleFonts.nunito(),
                    ),
                    backgroundColor: AppColors.green,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: Text(
              'RESET',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        title,
        style: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final Widget child;
  const _SettingCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingMd),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label, subtitle;
  final bool value;
  final Future<void> Function(bool) onChanged;

  const _ToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.primary,
          activeTrackColor: AppColors.primary.withValues(alpha: 0.4),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                fontSize: 14, color: AppColors.textSecondary)),
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }
}
