import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum Tone { info, wrong, correct, warn }

/// A coloured message box used for errors, tips and notices.
class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.text, this.tone = Tone.info, this.icon});

  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, ic) = switch (tone) {
      Tone.info => (LColors.violetTint, LColors.violetText, Icons.info_outline),
      Tone.wrong => (LColors.wrongBg, LColors.wrong, Icons.error_outline),
      Tone.correct => (LColors.correctBg, LColors.correct, Icons.check_circle_outline),
      Tone.warn => (LColors.coralBg, LColors.coralText, Icons.warning_amber_rounded),
    };
    return Semantics(
      liveRegion: tone == Tone.wrong,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? ic, color: fg, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: fg, fontWeight: FontWeight.w500, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LogoMark extends StatelessWidget {
  const LogoMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: LColors.violet, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.music_note_rounded, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Text('Langusic', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

void showSnack(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
