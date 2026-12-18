import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// PID2: choose native language, target language and level (AM-05, AM-06).
/// Also opened from the home screen to change them later.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  String? _native;
  String? _target;
  Level? _level;
  bool _busy = false;
  String? _error;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final p = AppScope.of(context).profile;
    _native = p?.nativeLanguage;
    _target = p?.targetLanguage;
    _level = p?.level;
  }

  Future<void> _save() async {
    if (_native == null || _target == null || _level == null) {
      setState(() => _error = 'Choose your native language, the language to learn and your level.');
      return;
    }
    if (_native == _target) {
      setState(() => _error = 'Pick a language to learn that is different from your native language.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).saveProfile(UserProfile(nativeLanguage: _native!, targetLanguage: _target!, level: _level!));
      if (widget.editing && mounted) Navigator.of(context).pop();
    } catch (_) {
      setState(() => _error = 'Could not save your choices. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: widget.editing ? AppBar(title: const Text('Languages and level')) : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (!widget.editing) ...[
                  Text('Set up your learning', style: t.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Lessons and translations will match these choices. You can change them any time.',
                    style: t.bodyLarge?.copyWith(color: LColors.muted),
                  ),
                  const SizedBox(height: 24),
                ],
                DropdownButtonFormField<String>(
                  key: const Key('native'),
                  initialValue: _native,
                  decoration: const InputDecoration(labelText: 'My native language'),
                  items: [for (final l in nativeLanguages) DropdownMenuItem(value: l, child: Text(l))],
                  onChanged: (v) => setState(() => _native = v),
                ),
                const SizedBox(height: 22),
                Text('I want to learn', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final l in targetLanguages)
                      ChoiceChip(
                        key: Key('target-$l'),
                        label: Text(l),
                        selected: _target == l,
                        onSelected: (_) => setState(() => _target = l),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Text('My level', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                for (final lv in Level.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _LevelCard(level: lv, selected: _level == lv, onTap: () => setState(() => _level = lv)),
                  ),
                if (_error != null) ...[const SizedBox(height: 6), MessageBanner(text: _error!, tone: Tone.wrong)],
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('saveSetup'),
                  onPressed: _busy ? null : _save,
                  child: Text(widget.editing ? 'Save' : 'Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level, required this.selected, required this.onTap});

  final Level level;
  final bool selected;
  final VoidCallback onTap;

  static const _hints = {
    Level.beginner: 'I know a few words',
    Level.intermediate: 'I can follow simple songs',
    Level.advanced: 'I understand most lyrics',
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? LColors.violetTint : LColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? LColors.violet : LColors.border, width: 1.5),
        ),
        child: InkWell(
          key: Key('level-${level.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(level.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(_hints[level]!, style: const TextStyle(color: LColors.muted)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, color: LColors.violet),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
