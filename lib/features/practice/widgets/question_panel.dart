import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../../learn/widgets/question_image_view.dart';

/// Prompt, illustration and tappable options of one [BankQuestion].
///
/// With [reveal] the right option turns green and a wrong choice red (study
/// mode). Without it the chosen option is only highlighted (exam mode).
class QuestionPanel extends StatelessWidget {
  const QuestionPanel({
    super.key,
    required this.question,
    required this.selected,
    required this.reveal,
    required this.onSelect,
    this.critical = false,
  });

  final BankQuestion question;
  final int? selected;
  final bool reveal;
  final ValueChanged<int>? onSelect;
  final bool critical;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        GlassCard(
          blur: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Chip(
                    label: 'Câu ${question.number}',
                    color: GlassColors.primary,
                  ),
                  if (critical)
                    const _Chip(
                      label: 'Điểm liệt',
                      color: GlassColors.warning,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                question.prompt,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
              QuestionImageView(questionNumber: question.number),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _OptionTile(
              label: question.labelAt(i),
              text: question.options[i],
              state: _stateOf(i),
              onTap: onSelect == null ? null : () => onSelect!(i),
            ),
          ),
      ],
    );
  }

  _OptionState _stateOf(int i) {
    if (reveal && selected != null) {
      if (i == question.answer) return _OptionState.correct;
      if (i == selected) return _OptionState.wrong;
      return _OptionState.idle;
    }
    return i == selected ? _OptionState.chosen : _OptionState.idle;
  }
}

enum _OptionState { idle, chosen, correct, wrong }

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String label;
  final String text;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final IconData? icon;
    switch (state) {
      case _OptionState.correct:
        accent = GlassColors.success;
        icon = Icons.check_circle;
      case _OptionState.wrong:
        accent = GlassColors.danger;
        icon = Icons.cancel;
      case _OptionState.chosen:
        accent = GlassColors.primary;
        icon = null;
      case _OptionState.idle:
        accent = Colors.white;
        icon = null;
    }
    final highlighted = state != _OptionState.idle;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: highlighted
                ? accent.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlighted ? accent.withValues(alpha: 0.7) : Colors.white24,
              width: highlighted ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: highlighted ? accent : Colors.white12,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: highlighted ? const Color(0xFF04121C) : Colors.white70,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 8),
                Icon(icon, color: accent, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
