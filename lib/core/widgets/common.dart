import 'package:flutter/material.dart';

import '../legal_sources.dart';
import '../theme/glass_theme.dart';

/// Section heading shared by every tab, with an optional round icon.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.icon, this.color = GlassColors.primary});
  final String text;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800));
    if (icon == null) return label;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.18),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(child: label),
      ],
    );
  }
}

/// Highlighted notice for disclaimers and legal notes, so they are not lost
/// as small grey text: amber frame, icon, readable size.
class DisclaimerNote extends StatelessWidget {
  const DisclaimerNote(this.text, {super.key, this.icon = Icons.info_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: GlassColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GlassColors.warning.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: GlassColors.warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style:
                  const TextStyle(color: GlassColors.warning, fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// A tappable row inside a [GlassCard] list: icon, title, optional subtitle and
/// trailing hint, with a chevron.
class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.opensExternally = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  /// Shows an "open in another app" arrow instead of a chevron.
  final bool opensExternally;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.35),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null) Text(trailing!, style: const TextStyle(color: GlassColors.neutral, fontSize: 13)),
          Icon(opensExternally ? Icons.open_in_new_rounded : Icons.chevron_right, color: Colors.white54, size: 20),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// One line with the legal text the exam numbers come from (see
/// [examLegalBasis]). Shown next to every exam.
class LegalBasisNote extends StatelessWidget {
  const LegalBasisNote({super.key, this.now});
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.gavel_rounded, size: 16, color: GlassColors.neutral),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            examLegalBasis(now ?? DateTime.now()),
            style: const TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    );
  }
}
