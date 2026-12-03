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

  Future<NewsResult> _start() {
    final future = _repository.load(widget.topic);
    // A new future can fail before the next frame attaches the FutureBuilder;
    // ignore() marks the error as handled here, the builder still sees it.
    future.ignore();
    return future;
  }

  void _reload() {
    // Block body on purpose: an arrow would return the Future to setState.
    setState(() {
      _future = _start();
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
                  return _NewsTile(item: item, now: now, onTap: () => _open(item.link));
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({required this.item, required this.now, required this.onTap});
  final NewsItem item;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ago = timeAgo(item.published, now);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, height: 1.3),
              ),
              if (item.summary.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: GlassColors.neutral, fontSize: 13, height: 1.35),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ago.isEmpty ? item.source : '${item.source} · $ago',
                      style: const TextStyle(
                        color: GlassColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.open_in_new_rounded, color: Colors.white54, size: 18),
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
