import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/brand.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/url_opener.dart';
import '../../../core/widgets/common.dart';
import '../../profile/screens/faq_screen.dart';
import '../data/utility_links.dart';
import '../logic/exam_structure_config.dart';
import '../logic/news_feed.dart';
import 'exam_structure_screen.dart';
import 'feedback_screen.dart';
import 'news_screen.dart';

/// Tab 4, "Tiện ích": official lookups, news, feedback and support, and the
/// legal information. Opens instantly: nothing here touches the network until
/// the user taps a row.
class UtilitiesScreen extends StatelessWidget {
  const UtilitiesScreen({
    super.key,
    this.opener = openExternal,
    this.newsRepository,
    this.examStructureRepository,
    this.supportEmail = Brand.supportEmail,
  });

  final UrlOpener opener;
  final NewsRepository? newsRepository;
  final ExamStructureRepository? examStructureRepository;
  final String supportEmail;

  Future<void> _open(BuildContext context, String url) async {
    final ok = await opener(Uri.parse(url));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được liên kết.')),
      );
    }
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _mailSupport(BuildContext context) async {
    final ok = await opener(Uri.parse('mailto:${supportEmail.trim()}'));
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: supportEmail.trim()));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã sao chép địa chỉ email hỗ trợ.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMailbox = supportEmail.trim().isNotEmpty;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Tiện ích', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          const Text(
            Brand.fullName,
            style: TextStyle(color: GlassColors.neutral, fontSize: 13),
          ),
          const SizedBox(height: 18),
          const SectionTitle('Tra cứu'),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                GlassTile(
                  icon: Icons.rule_rounded,
                  color: const Color(0xFF22C55E),
                  title: 'Cấu trúc đề thi theo hạng',
                  subtitle: 'Số câu, thời gian, điểm đạt — hiện hành và từ 01/03/2027.',
                  onTap: () => _push(
                    context,
                    ExamStructureScreen(repository: examStructureRepository),
                  ),
                ),
                const Divider(height: 1),
                for (var i = 0; i < lookupLinks.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  GlassTile(
                    icon: lookupLinks[i].icon,
                    color: lookupLinks[i].color,
                    title: lookupLinks[i].title,
                    subtitle: lookupLinks[i].subtitle,
                    opensExternally: true,
                    onTap: () => _open(context, lookupLinks[i].url),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Tin tức'),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                GlassTile(
                  icon: Icons.newspaper_rounded,
                  color: const Color(0xFF3B82F6),
                  title: NewsTopic.traffic.title,
                  subtitle: 'Luật, xử phạt, tai nạn, hạ tầng giao thông.',
                  onTap: () => _push(
                    context,
                    NewsScreen(topic: NewsTopic.traffic, repository: newsRepository, opener: opener),
                  ),
                ),
                const Divider(height: 1),
                GlassTile(
                  icon: Icons.school_rounded,
                  color: const Color(0xFF14B8A6),
                  title: NewsTopic.training.title,
                  subtitle: 'Quy định mới về thi, cấp giấy phép lái xe.',
                  onTap: () => _push(
                    context,
                    NewsScreen(topic: NewsTopic.training, repository: newsRepository, opener: opener),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Góp ý & hỗ trợ'),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                GlassTile(
                  icon: Icons.rate_review_rounded,
                  color: const Color(0xFFA855F7),
                  title: 'Gửi góp ý, báo lỗi câu hỏi',
                  subtitle: 'Soạn nội dung rồi gửi bằng ứng dụng thư của bạn.',
                  onTap: () => _push(
                    context,
                    FeedbackScreen(supportEmail: supportEmail, opener: opener),
                  ),
                ),
                const Divider(height: 1),
                if (hasMailbox)
                  GlassTile(
                    icon: Icons.email_rounded,
                    color: const Color(0xFFF59E0B),
                    title: 'Email hỗ trợ',
                    subtitle: supportEmail.trim(),
                    opensExternally: true,
                    onTap: () => _mailSupport(context),
                  )
                else
                  GlassTile(
                    icon: Icons.support_agent_rounded,
                    color: const Color(0xFFF59E0B),
                    title: 'Trang hỗ trợ của dự án',
                    subtitle: 'Xem và gửi yêu cầu trên GitHub.',
                    opensExternally: true,
                    onTap: () => _open(context, Brand.issuesUrl),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Thông tin'),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: GlassTile(
              icon: Icons.help_outline,
              color: GlassColors.primary,
              title: 'Câu hỏi thường gặp & Trách nhiệm',
              onTap: () => _push(context, FaqAndTermsScreen(opener: opener)),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '${Brand.fullName} là công cụ ôn luyện độc lập, không phải ứng dụng chính thức của '
            'Cục Cảnh sát giao thông. Các liên kết ở trên mở trang của bên thứ ba.',
            style: TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
