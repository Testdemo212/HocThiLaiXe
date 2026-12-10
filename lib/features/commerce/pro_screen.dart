import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/layout.dart';
import '../../core/theme/glass_theme.dart';
import '../../core/url_opener.dart';
import '../../core/widgets/common.dart';
import '../content/remote_content.dart';
import 'pro_service.dart';

/// "Gói Pro": what it adds, the account's status and how to get it.
class ProScreen extends StatelessWidget {
  const ProScreen({super.key, required this.uid});

  /// Account id, shown so the admin can activate the plan for it.
  final String? uid;

  static const benefits = <(IconData, String, String)>[
    (
      Icons.all_inclusive_rounded,
      'Mở phòng không giới hạn',
      'Thi đua một mình và phòng thi bạn bè online, không giới hạn số lần mở.'
    ),
    (
      Icons.bookmark_added_rounded,
      'Lưu vĩnh viễn',
      'Câu đã lưu và Bài học của tôi giữ tới khi bạn xóa, không tự xóa sau 48 giờ.'
    ),
    (Icons.cloud_done_rounded, 'Sao lưu theo tài khoản', 'Bài học và tiến độ đi theo tài khoản sang máy mới.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(title: const Text('Gói Pro')),
        body: ValueListenableBuilder<ProStatus>(
          valueListenable: ProService.instance.status,
          builder: (context, s, _) {
            final pricing = ContentService.instance.current.value.pricing;
            return ListView(
              padding: withBottomInset(context, const EdgeInsets.all(16)),
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.isPro ? 'Bạn đang dùng gói Pro' : 'Bạn đang dùng bản miễn phí',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.isPro
                            ? 'Hiệu lực đến ${_date(s.proUntil!)}.'
                            : 'Còn ${s.freeLeft}/${ProService.freeOpens} lượt mở phòng miễn phí. '
                                'Câu đã lưu và bài học tự xóa sau 48 giờ.',
                        style: const TextStyle(color: GlassColors.neutral, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final (icon, title, body) in benefits)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon, color: GlassColors.primary),
                    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(body),
                  ),
                const SizedBox(height: 8),
                if (pricing.isNotEmpty && ProService.salesOpen) ...[
                  Text(pricing, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 10),
                ],
                if (!s.isPro) ...[
                  const Text(
                    'Ứng dụng đang trong giai đoạn thử nghiệm và chưa bán gói Pro, không thu bất kỳ khoản phí nào. '
                    'Nếu bạn cần thêm lượt mở phòng để thử, hãy liên hệ: gói Pro được mở miễn phí cho tài khoản của bạn.',
                    style: TextStyle(height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('pro-contact'),
                    onPressed: uid == null
                        ? null
                        : () => openExternal(Uri(
                              scheme: 'mailto',
                              path: Brand.supportEmail,
                              queryParameters: {
                                'subject': 'Xin thêm lượt mở phòng ${Brand.name}',
                                'body': 'Mã tài khoản: $uid\n',
                              },
                            )),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                    icon: const Icon(Icons.mail_outline),
                    label: const Text('Liên hệ xin thêm lượt'),
                  ),
                  if (uid == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text('Cần đăng nhập trước khi liên hệ.', style: TextStyle(color: GlassColors.warning)),
                    ),
                ],
                const SizedBox(height: 16),
                const DisclaimerNote(
                  'Gói Pro mở thêm tính năng luyện tập. Điểm số trong ứng dụng chỉ để tự luyện tập, '
                  'không thay thế kỳ sát hạch chính thức.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
