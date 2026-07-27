import 'package:flutter/material.dart';
import '../../../core/constants/voice_commands.dart';
import '../../../core/theme/app_palette.dart';

/// The Raha voice interaction sheet.
///
/// This UI demonstrates the *safety-gated* command flow end to end:
///   1. The patient speaks (simulated here with example phrases, incl. mixed
///      Urdu/English, since ASR isn't wired yet).
///   2. The transcript is resolved against the CLOSED command registry via
///      [VoiceCommandRegistry.resolve].
///   3. Only if a known [VoiceIntent] comes back is [onIntent] invoked. An
///      unrecognised phrase produces a safe "please try again" — never a
///      fabricated action.
class RahaVoiceSheet extends StatefulWidget {
  final void Function(VoiceIntent intent) onIntent;
  const RahaVoiceSheet({super.key, required this.onIntent});

  @override
  State<RahaVoiceSheet> createState() => _RahaVoiceSheetState();
}

class _RahaVoiceSheetState extends State<RahaVoiceSheet> {
  String _status = 'Tap a phrase to try Raha';
  VoiceIntent? _lastMatched;

  // Stand-in for live speech: representative utterances including code-switching.
  static const _examples = [
    'I took my medicine',
    'Dawai le li',
    'When is my next medicine?',
    'Madad karo!', // Urdu: "help me"
    'Call my caretaker',
    'Xghhh mumble', // deliberately unrecognisable → safe rejection
  ];

  void _process(String phrase) {
    final intent = VoiceCommandRegistry.resolve(phrase);
    setState(() {
      _lastMatched = intent;
      if (intent == null) {
        _status = 'Sorry, I didn\'t catch that. Please try again.';
      } else {
        _status = 'Understood: "${_intentLabel(intent)}"';
      }
    });
    if (intent != null) {
      // Safety gate passed — hand a known enum value back to the dashboard.
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          Navigator.of(context).pop();
          widget.onIntent(intent);
        }
      });
    }
  }

  String _intentLabel(VoiceIntent intent) => switch (intent) {
        VoiceIntent.logDose => 'Log my dose',
        VoiceIntent.triggerSos => 'Send SOS',
        VoiceIntent.nextMedication => 'Next medicine',
        VoiceIntent.callCaretaker => 'Call caretaker',
        VoiceIntent.cancel => 'Cancel',
        VoiceIntent.help => 'Help',
        VoiceIntent.repeat => 'Repeat',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: AppPalette.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppPalette.brand.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _lastMatched == null && _status.startsWith('Sorry')
                    ? Icons.hearing_disabled_rounded
                    : Icons.mic_rounded,
                size: 52,
                color: AppPalette.brand,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _status,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 8),
          Text('Try saying:',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppPalette.slate)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _examples
                .map((p) => ActionChip(
                      label: Text(p, style: const TextStyle(fontSize: 17)),
                      onPressed: () => _process(p),
                      backgroundColor: AppPalette.patientSurface,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          Text(
            'Raha only understands a fixed set of safe commands. It will never '
            'do anything you did not ask for.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppPalette.slate, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}
