import 'package:flutter/material.dart';

import '../../features/practice/models/practice_exam_config.dart';
import '../theme/glass_theme.dart';

/// Opens a sheet with one tile per licence and returns the chosen code, or
/// null if dismissed. Replaces the long row of chips.
Future<String?> showLicenseSheet(BuildContext context, {required String selected, required DateTime now}) {
  return showModalBottomSheet<String>(
    context: context,
    // Let the sheet grow to its content (two rows of licences) on short screens.
    isScrollControlled: true,
    backgroundColor: const Color(0xFF14233A),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Chọn hạng bằng đang ôn', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                'Số câu, thời gian và điểm đạt theo quy định hiện hành của từng hạng.',
                style: TextStyle(color: GlassColors.neutral, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                // Fixed tile height so the sheet stays short on any screen width.
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 92,
                ),
                children: [
                  for (final code in PracticeExamConfig.licenseCodes)
                    _LicenseTile(
                      key: ValueKey('license-$code'),
                      code: code,
                      config: PracticeExamConfig.forLicenseOn(code, now)!,
                      selected: code == selected,
                      onTap: () => Navigator.pop(context, code),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LicenseTile extends StatelessWidget {
  const _LicenseTile(
      {super.key, required this.code, required this.config, required this.selected, required this.onTap});
  final String code;
  final PracticeExamConfig config;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: selected
              ? const LinearGradient(colors: [Color(0xFF5EEAD4), GlassColors.primary])
              : LinearGradient(colors: [Colors.white.withValues(alpha: 0.12), Colors.white.withValues(alpha: 0.05)]),
          border: Border.all(color: Colors.white.withValues(alpha: selected ? 0.6 : 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              code,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: selected ? const Color(0xFF04121C) : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${config.questionCount} câu · ${config.durationMinutes}\'',
              style: TextStyle(fontSize: 12, color: selected ? const Color(0xFF04121C) : GlassColors.neutral),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact glass button showing the current licence; tapping opens the sheet.
class LicensePickerButton extends StatelessWidget {
  const LicensePickerButton({super.key, required this.selected, required this.now, required this.onSelected});
  final String selected;
  final DateTime now;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('license-picker'),
        borderRadius: BorderRadius.circular(22),
        onTap: () async {
          final code = await showLicenseSheet(context, selected: selected, now: now);
          if (code != null) onSelected(code);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient:
                LinearGradient(colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.06)]),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.badge_rounded, color: GlassColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hạng $selected', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const Text(
                      'Hạng bằng đang ôn',
                      style: TextStyle(color: GlassColors.neutral, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Text('Đổi hạng', style: TextStyle(color: GlassColors.primary, fontWeight: FontWeight.w700)),
              const Icon(Icons.expand_more_rounded, color: GlassColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
