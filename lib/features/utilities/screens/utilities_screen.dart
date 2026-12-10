import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/brand.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/url_opener.dart';
import '../../../core/widgets/common.dart';
import '../../profile/screens/faq_screen.dart';
import '../data/utility_links.dart';
import '../logic/news_feed.dart';
import 'feedback_screen.dart';
import 'news_screen.dart';

/// Tab 4, "Tiện ích". Everything is shown on the page itself: the latest
/// headlines, the frequently asked questions and the official lookups. Web
/// pages open inside the app (see [openExternal]). News is fetched only once
/// the tab is actually on screen, never while it waits hidden in the shell.
class UtilitiesScreen extends StatefulWidget {
  const UtilitiesScreen({
    super.key,
    this.opener = openExternal,
    this.newsRepository,
    this.supportEmail = Brand.supportEmail,
    this.now,
  });

  final UrlOpener opener;
  final NewsRepository? newsRepository;
  final String supportEmail;
  final DateTime? now;

  /// Headlines shown on the page per topic; the rest is one tap away.
  static const inlineNews = 4;

  /// Questions shown on the page; the full list with the legal terms is one tap away.
  static const inlineFaqs = 5;

  @override
  State<UtilitiesScreen> createState() => _UtilitiesScreenState();
}

class _UtilitiesScreenState extends State<UtilitiesScreen> {
  late final NewsRepository _news = widget.newsRepository ?? NewsRepository();
  NewsTopic _topic = NewsTopic.traffic;
  final Map<NewsTopic, Future<NewsResult>> _loads = {};
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hidden tabs of the shell's IndexedStack run with tickers off.
    final visible = TickerMode.of(context);
    if (visible && !_visible) _ensureLoaded(_topic);
    _visible = visible;
  }

  Future<NewsResult> _ensureLoaded(NewsTopic topic, {bool reload = false}) {
    if (reload || !_loads.containsKey(topic)) {
      final future = _news.load(topic, force: reload);
      future.ignore();
      _loads[topic] = future;
    }
    return _loads[topic]!;
  }

  Future<void> _open(String url) async {
    final ok = await widget.opener(Uri.parse(url));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được liên kết.')),
      );
    }
  }

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _mailSupport() async {
    final email = widget.supportEmail.trim();
    final ok = await widget.opener(Uri.parse('mailto:$email'));
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: email));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã sao chép địa chỉ email hỗ trợ.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMailbox = widget.supportEmail.trim().isNotEmpty;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Tiện ích', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          const Text('${Brand.fullName} · ${Brand.publisherLine}',
              style: TextStyle(color: GlassColors.neutral, fontSize: 13)),
          const SizedBox(height: 18),
          const SectionTitle('Tin mới', icon: Icons.newspaper_rounded, color: Color(0xFFEF4444)),
          const SizedBox(height: 10),
          _TopicSwitch(
            value: _topic,
            onChanged: (t) => setState(() {
              _topic = t;
              _ensureLoaded(t);
            }),
          ),
          const SizedBox(height: 10),
          _InlineNews(
            future: _loads[_topic],
            now: widget.now ?? DateTime.now(),
            onOpen: _open,
            onRetry: () => setState(() {
              _ensureLoaded(_topic, reload: true);
            }),
            onMore: () => _push(NewsScreen(topic: _topic, repository: _news, opener: widget.opener)),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Hỏi đáp nhanh', icon: Icons.quiz_rounded),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Column(
                children: [
                  for (final faq in FaqAndTermsScreen.faqs.take(UtilitiesScreen.inlineFaqs))
                    ExpansionTile(
                      iconColor: GlassColors.primary,
                      collapsedIconColor: Colors.white54,
                      title: Text(faq.question, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Text(faq.answer, style: const TextStyle(color: Colors.white70, height: 1.5)),
                      ],
                    ),
                  const Divider(height: 1),
                  GlassTile(
                    icon: Icons.help_outline,
                    color: GlassColors.primary,
                    title: 'Tất cả câu hỏi, căn cứ pháp lý & trách nhiệm',
                    onTap: () => _push(FaqAndTermsScreen(opener: widget.opener)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Tra cứu', icon: Icons.manage_search_rounded, color: Color(0xFF14B8A6)),
          const SizedBox(height: 10),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < lookupLinks.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  GlassTile(
                    icon: lookupLinks[i].icon,
                    color: lookupLinks[i].color,
                    title: lookupLinks[i].title,
                    subtitle: lookupLinks[i].subtitle,
                    onTap: () => _open(lookupLinks[i].url),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Góp ý & hỗ trợ', icon: Icons.support_agent_rounded, color: Color(0xFFA855F7)),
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
                  onTap: () => _push(FeedbackScreen(supportEmail: widget.supportEmail, opener: widget.opener)),
                ),
                const Divider(height: 1),
                if (hasMailbox)
                  GlassTile(
                    icon: Icons.email_rounded,
                    color: const Color(0xFFF59E0B),
                    title: 'Email hỗ trợ',
                    subtitle: widget.supportEmail.trim(),
                    opensExternally: true,
                    onTap: _mailSupport,
                  )
                else
                  GlassTile(
                    icon: Icons.support_agent_rounded,
                    color: const Color(0xFFF59E0B),
                    title: 'Trang hỗ trợ của dự án',
                    subtitle: 'Xem và gửi yêu cầu trên GitHub.',
                    onTap: () => _open(Brand.issuesUrl),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const DisclaimerNote(
            '${Brand.name} là công cụ ôn luyện độc lập, không phải ứng dụng chính thức của '
            'Cục Cảnh sát giao thông. Tin và trang tra cứu thuộc về bên thứ ba, mở ngay trong ứng dụng.',
            icon: Icons.gpp_maybe_rounded,
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(Brand.copyright, style: TextStyle(color: GlassColors.neutral, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _TopicSwitch extends StatelessWidget {
  const _TopicSwitch({required this.value, required this.onChanged});
  final NewsTopic value;
  final ValueChanged<NewsTopic> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<NewsTopic>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: NewsTopic.traffic, label: Text('Giao thông')),
        ButtonSegment(value: NewsTopic.training, label: Text('Sát hạch & đào tạo')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _InlineNews extends StatelessWidget {
  const _InlineNews({
    required this.future,
    required this.now,
    required this.onOpen,
    required this.onRetry,
    required this.onMore,
  });

  final Future<NewsResult>? future;
  final DateTime now;
  final ValueChanged<String> onOpen;
  final VoidCallback onRetry;
  final VoidCallback onMore;

  Widget _note(String text, {bool retry = false}) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: const TextStyle(color: GlassColors.neutral, height: 1.4)),
            if (retry) ...[
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (future == null) return _note('Đang tải tin…');
    return FutureBuilder<NewsResult>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return _note('Đang tải tin…');
        if (snapshot.hasError) {
          return _note('Không tải được tin. Kiểm tra kết nối mạng rồi thử lại.', retry: true);
        }
        final result = snapshot.data!;
        final items = result.items;
        if (items.isEmpty) return _note('Chưa có bài mới về chủ đề này.', retry: true);
        final at = result.fetchedAt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Tin trực tiếp từ ${result.reachedSources} báo'
                    '${at == null ? '' : ' · cập nhật ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}'}',
                    style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
                  ),
                ),
                IconButton(
                  tooltip: 'Tải tin mới',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final item in items.take(UtilitiesScreen.inlineNews)) ...[
              NewsTile(item: item, now: now, onTap: () => onOpen(item.link)),
              const SizedBox(height: 10),
            ],
            if (items.length > UtilitiesScreen.inlineNews)
              TextButton(onPressed: onMore, child: Text('Xem thêm ${items.length - UtilitiesScreen.inlineNews} tin')),
          ],
        );
      },
    );
  }
}
