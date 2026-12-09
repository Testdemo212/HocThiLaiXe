import 'package:flutter/material.dart';

import '../../core/theme/glass_theme.dart';
import '../../core/url_opener.dart';
import 'remote_content.dart';

/// "Quy định mới" on the home screen: notices the admins published, each with
/// its legal source. Hidden when there is none.
class NoticesCard extends StatelessWidget {
  const NoticesCard({super.key, required this.content});
  final ValueNotifier<RemoteContent> content;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RemoteContent>(
      valueListenable: content,
      builder: (context, c, _) {
        if (c.notices.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: GlassColors.warning.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: GlassColors.warning.withValues(alpha: 0.55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.campaign_rounded, color: GlassColors.warning),
                    SizedBox(width: 8),
                    Text('Quy định mới', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
                for (final n in c.notices.take(3)) ...[
                  const SizedBox(height: 10),
                  Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (n.date.isNotEmpty)
                    Text('Áp dụng từ ${n.date}', style: const TextStyle(color: GlassColors.warning, fontSize: 12.5)),
                  if (n.body.isNotEmpty) Text(n.body, style: const TextStyle(height: 1.4, fontSize: 13.5)),
                  InkWell(
                    onTap: n.url.isEmpty ? null : () => openExternal(Uri.parse(n.url)),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Căn cứ: ${n.source}${n.url.isEmpty ? '' : ' ↗'}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: n.url.isEmpty ? GlassColors.neutral : GlassColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
