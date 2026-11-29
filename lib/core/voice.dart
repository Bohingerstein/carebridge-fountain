import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'strings.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';

/// Platform speech recognition (FR-19). Audio is never stored; only the text
/// reaches the app and the user can edit it before sending.
class VoiceInput {
  VoiceInput._();
  static final instance = VoiceInput._();

  /// Names the recognizer would otherwise misspell (demo family and medications).
  static const _phrases = [
    'Fatma', 'Ayşe', 'Mehmet', 'Zeynep', 'Nermin', 'tansiyon', 'kardiyoloji',
    'Amlodipin', 'Pantoprazol', 'Atorvastatin', 'Asetilsalisilik asit',
  ];

  final SpeechToText _speech = SpeechToText();
  bool _ready = false;
  String _localeId = 'tr_TR';
  VoidCallback? _onStopped;

  Future<bool> _init() async {
    if (_ready) return true;
    _ready = await _speech.initialize(
      onStatus: (status) {
        if (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus) _onStopped?.call();
      },
      onError: (_) => _onStopped?.call(),
    );
    if (!_ready) return false;
    final locales = await _speech.locales();
    final turkish = locales.where((l) => l.localeId.toLowerCase().startsWith('tr')).firstOrNull;
    if (turkish != null) _localeId = turkish.localeId;
    return true;
  }

  /// Starts listening; [onText] receives the full transcript so far.
  /// Returns false when recognition or the microphone is unavailable.
  Future<bool> start({required ValueChanged<String> onText, required VoidCallback onStopped}) async {
    if (!await _init()) return false;
    _onStopped = onStopped;
    await _speech.listen(
      onResult: (result) => onText(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
        autoPunctuation: true,
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(seconds: 60),
        contextualPhrases: _phrases,
      ),
    );
    return _speech.isListening;
  }

  Future<void> stop() async {
    _onStopped = null;
    await _speech.stop();
  }
}

/// Round microphone button that dictates into [controller], appending to any
/// text already typed. [onVoice] fires once speech produced text.
class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.controller,
    this.onVoice,
    this.onListeningChanged,
    this.autoStart = false,
    this.size = AppSize.buttonPrimary,
  });

  final TextEditingController controller;
  final VoidCallback? onVoice;
  final ValueChanged<bool>? onListeningChanged;
  final bool autoStart;
  final double size;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    if (_listening) VoiceInput.instance.stop();
    super.dispose();
  }

  void _setListening(bool value) {
    if (!mounted || _listening == value) return;
    setState(() => _listening = value);
    widget.onListeningChanged?.call(value);
  }

  Future<void> _start() async {
    final base = widget.controller.text.trim();
    _setListening(true);
    final ok = await VoiceInput.instance.start(
      onText: (words) {
        if (!mounted || words.isEmpty) return;
        final text = base.isEmpty ? words : '$base $words';
        widget.controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
        widget.onVoice?.call();
      },
      onStopped: () => _setListening(false),
    );
    if (ok) return;
    _setListening(false);
    if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text(S.voiceUnavailable)));
  }

  Future<void> _stop() async {
    await VoiceInput.instance.stop();
    _setListening(false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: AppColors.primaryHalo, spreadRadius: AppSize.halo)],
      ),
      child: FilledButton(
        onPressed: _listening ? _stop : _start,
        style: FilledButton.styleFrom(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
          backgroundColor: AppColors.primary,
        ),
        child: Icon(
          _listening ? Icons.stop_rounded : Icons.mic_none,
          color: AppColors.onPrimary,
          semanticLabel: _listening ? S.stopListening : S.speak,
        ),
      ),
    );
  }
}
