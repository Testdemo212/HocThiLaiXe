import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';

/// Tab 3, "Thi đua". The multiplayer rooms are not connected to a backend
/// yet, so this tab says so plainly instead of asking the learner to sign in.
class StudyRoomsScreen extends StatelessWidget {
  const StudyRoomsScreen({super.key});

  static const _features = <_Feature>[
    _Feature(
      icon: Icons.meeting_room_rounded,
      color: Color(0xFFF59E0B),
      title: 'Tạo phòng thi',
      hint: 'Chọn hạng, số câu và mời bạn bè bằng mã phòng.',
    ),
    _Feature(
      icon: Icons.pin_rounded,
      color: Color(0xFF3B82F6),
      title: 'Vào phòng bằng mã',
      hint: 'Nhập mã do người tạo phòng gửi để thi cùng nhau.',
    ),
    _Feature(
      icon: Icons.leaderboard_rounded,
      color: Color(0xFF34D399),
      title: 'Bảng xếp hạng',
      hint: 'So điểm với bạn cùng phòng sau mỗi lượt thi.',
    ),
    _Feature(
      icon: Icons.event_repeat_rounded,
      color: Color(0xFFA855F7),
      title: 'Giới hạn 5 lượt mỗi ngày',
      hint: 'Giữ công bằng và tránh lạm dụng máy chủ.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Lớp Thi Đua', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Thi thử cùng bạn bè và xem ai làm tốt hơn.',
            style: TextStyle(color: GlassColors.neutral),
          ),
          const SizedBox(height: 16),
          GlassCard(
            blur: 0,
            opacity: 0.12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: GlassColors.warning, size: 32),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Tính năng đang phát triển',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: GlassColors.warning.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Sắp ra mắt',
                        style: TextStyle(
                          color: GlassColors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Phòng thi nhiều người chưa kết nối với máy chủ nên hiện chưa có phòng hoạt động. '
                  'Bạn không cần đăng nhập để học và thi thử ở Trang chủ và Ôn luyện.',
                  style: TextStyle(color: GlassColors.neutral, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Bạn sẽ có', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final feature in _features) ...[
            _FeatureTile(feature: feature),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          const Text(
            'Khi mở, phần này cần tài khoản. Đăng nhập và đăng xuất nằm ở tab Cá nhân.',
            textAlign: TextAlign.center,
            style: TextStyle(color: GlassColors.neutral, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Feature {
  const _Feature({
    required this.icon,
    required this.color,
    required this.title,
    required this.hint,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String hint;
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature});
  final _Feature feature;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: feature.color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: feature.color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(feature.icon, color: feature.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  feature.hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_clock_rounded, color: GlassColors.neutral, size: 20),
        ],
      ),
    );
  }
}
