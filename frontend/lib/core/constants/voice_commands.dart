/// Raha voice layer — the FIXED command registry (hard safety boundary).
///
/// SAFETY RULE (do not weaken): every spoken utterance is mapped to one of the
/// [VoiceIntent] values below by matching against this closed keyword table.
/// If no entry matches with sufficient confidence, Raha asks the user to repeat
/// — it must NEVER synthesise or execute an action outside this list. The AI is
/// only allowed to *classify into* this enum, never to *invent* a new action.
///
/// Code-switching: keyword sets deliberately include Urdu and Roman-Urdu forms
/// alongside English so mixed "Urdu/English" speech resolves to the same intent.
enum VoiceIntent {
  logDose,
  triggerSos,
  nextMedication,
  callCaretaker,
  cancel,
  help,
  repeat,
}

/// A single command in the registry: an intent plus every keyword/phrase
/// (English + Urdu + Roman-Urdu) that is allowed to trigger it.
class VoiceCommand {
  final VoiceIntent intent;
  final List<String> keywords;
  final String description;

  const VoiceCommand({
    required this.intent,
    required this.keywords,
    required this.description,
  });
}

class VoiceCommandRegistry {
  VoiceCommandRegistry._();

  /// The ONLY actions Raha can perform. Nothing off this list is executable.
  static const List<VoiceCommand> commands = [
    VoiceCommand(
      intent: VoiceIntent.logDose,
      description: 'Mark the current/next medication dose as taken.',
      keywords: [
        'log dose', 'taken', 'i took it', 'took my medicine', 'mark taken',
        'dawai le li', 'dawa li', 'goli le li', 'دوائی لے لی', 'دوا لے لی',
      ],
    ),
    VoiceCommand(
      intent: VoiceIntent.triggerSos,
      description: 'Raise an emergency SOS to the linked caretaker.',
      keywords: [
        'help', 'emergency', 'sos', 'call for help', 'i need help',
        'madad', 'bachao', 'madad karo', 'مدد', 'بچاؤ',
      ],
    ),
    VoiceCommand(
      intent: VoiceIntent.nextMedication,
      description: 'Ask when the next medication is due.',
      keywords: [
        'next medicine', 'next dose', 'when is my medicine', 'what do i take next',
        'agli dawai', 'agli dawa kab', 'اگلی دوائی',
      ],
    ),
    VoiceCommand(
      intent: VoiceIntent.callCaretaker,
      description: 'Place a (non-emergency) call to the linked caretaker.',
      keywords: [
        'call caretaker', 'call my caretaker', 'phone my carer',
        'caretaker ko call', 'call karo', 'کیئر ٹیکر کو کال',
      ],
    ),
    VoiceCommand(
      intent: VoiceIntent.cancel,
      description: 'Cancel the current action.',
      keywords: ['cancel', 'stop', 'never mind', 'rehne do', 'band karo', 'روکو', 'رہنے دو'],
    ),
    VoiceCommand(
      intent: VoiceIntent.help,
      description: 'Explain what Raha can do.',
      keywords: ['what can you do', 'help me', 'commands', 'kya kar sakti ho', 'کیا کر سکتی ہو'],
    ),
    VoiceCommand(
      intent: VoiceIntent.repeat,
      description: 'Repeat the last thing Raha said.',
      keywords: ['repeat', 'say again', 'dobara bolo', 'phir se', 'دوبارہ بولو'],
    ),
  ];

  /// Resolves a transcript to a known intent, or `null` if nothing matches.
  ///
  /// This is intentionally a simple, auditable keyword match — the safety
  /// property is that the output is *always* one of the closed [VoiceIntent]
  /// values or `null`. A production build would run this after an ASR + a
  /// confidence threshold, but the closed-list guarantee stays identical.
  static VoiceIntent? resolve(String transcript) {
    final text = transcript.toLowerCase().trim();
    if (text.isEmpty) return null;
    for (final command in commands) {
      for (final keyword in command.keywords) {
        if (text.contains(keyword.toLowerCase())) return command.intent;
      }
    }
    return null; // no fabricated fallback — caller must re-prompt.
  }
}
