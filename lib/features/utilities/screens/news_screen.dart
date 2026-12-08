import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../core/url_opener.dart';
import '../logic/news_feed.dart';
import '../../../core/layout.dart';

/// Headlines from public RSS feeds for one [NewsTopic]. Tapping a headline opens
/// the original article in the browser.
class NewsScreen extends StatefulWidget {
  const NewsScreen({
    super.key,
    required this.topic,
    this.repository,
    this.opener = openExternal,
    this.now,
  });

  final NewsTopic topic;
  final NewsRepository? repository;
  final UrlOpener opener;
  final DateTime? now;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  late final NewsRepository _repository = widget.repository ?? NewsRepository();
  late Future<NewsResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _start();
  }

  Future<NewsResult> _start({bool force = false}) {
    final future = _repository.load(widget.topic, force: force);
    // A new future can fail before the next frame attaches the FutureBuilder;
    // ignore() marks the error as handled here, the builder still sees it.
    future.ignore();
    return future;
  }

  void _reload() {
    // Block body on purpose: an arrow would return the Future to setState.
    setState(() {
      _future = _start(force: true);
    });
  }

  Future<void> _open(String link) async {
    final ok = await widget.opener(Uri.parse(link));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được liên kết.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(widget.topic.title), backgroundColor: Colors.transparent),
        body: FutureBuilder<NewsResult>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              // Static text: a spinner keeps frames scheduled and stalls tests.
              return const Center(child: Text('Đang tải tin…'));
            }
            if (snapshot.hasError) {
              return _Message(
                icon: Icons.wifi_off_rounded,
                text: 'Không tải được tin. Kiểm tra kết nối mạng rồi thử lại.',
                onRetry: _reload,
              );
            }
            final result = snapshot.data!;
            if (result.items.isEmpty) {
              return _Message(
                icon: Icons.inbox_rounded,
                text: 'Chưa có bài mới về chủ đề này trong các nguồn hiện tại.',
                onRetry: _reload,
              );
            }
            final now = widget.now ?? DateTime.now();
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future.catchError((_) => const NewsResult(
                      items: [],
                      reachedSources: 0,
                      totalSources: 0,
                    ));
              },
              child: ListView.separated(
                padding: withBottomInset(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
                itemCount: result.items.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == result.items.length) {
                    return Text(
                      'Tin do các báo đăng tải, ứng dụng chỉ hiển thị tiêu đề và trích đoạn ngắn. '
                      'Bấm vào bài để đọc bản gốc trên trang của báo. '
                      'Đã đọc ${result.reachedSources}/${result.totalSources} nguồn.',
                      style: const TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.4),
                    );
                  }
                  final item = result.items[index];
                  return NewsTile(item: item, now: now, onTap: () => _open(item.link));
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class NewsTile extends StatelessWidget {
  const NewsTile({super.key, required this.item, required this.now, required this.onTap});
  final NewsItem item;
  final DateTime now;
  final VoidCallback onTap;

  static const _palette = [
    Color(0xFFEF4444),
    Color(0xFF3B82F6),
    Color(0xFF14B8A6),
    Color(0xFFF59E0B),
    Color(0xFFA855F7),
    Color(0xFF22C55E),
  ];

  @override
  Widget build(BuildContext context) {
    final ago = timeAgo(item.published, now);
    final domain = sourceDomain(item.link);
    final color = _palette[item.source.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
    final initials = item.source.split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join();
    return GlassCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Publisher first, like a news reader: who wrote it and when.
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
                    child: Text(initials,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.source,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                  if (ago.isNotEmpty) Text(ago, style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 10),
              if (item.imageUrl != null) _NewsImage(url: item.imageUrl!),
              Text(
                item.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.3),
              ),
              if (item.summary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.public_rounded, size: 15, color: GlassColors.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      domain.isEmpty ? 'Đọc bài gốc' : 'Đọc bài gốc trên $domain',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: GlassColors.primary, fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Icon(Icons.open_in_new_rounded, color: Colors.white54, size: 17),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, required this.onRetry});
  final IconData icon;
  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: GlassColors.neutral),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}

/// Article picture. A picture the publisher blocks or that fails to load
/// takes no room at all instead of leaving an empty grey box.
class _NewsImage extends StatefulWidget {
  const _NewsImage({required this.url});
  final String url;

  @override
  State<_NewsImage> createState() => _NewsImageState();
}

class _NewsImageState extends State<_NewsImage> {
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.network(
            widget.url,
            fit: BoxFit.cover,
            cacheWidth: 720,
            loadingBuilder: (context, child, progress) => progress == null ? child : Container(color: Colors.white10),
            errorBuilder: (context, error, stack) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_failed) setState(() => _failed = true);
              });
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}
