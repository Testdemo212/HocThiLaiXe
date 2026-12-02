import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';

/// Frequently asked questions plus the legal disclaimer and terms of use.
class FaqAndTermsScreen extends StatelessWidget {
  const FaqAndTermsScreen({super.key});

  static const faqs = <({String question, String answer})>[
    (
      question: 'App này có thay thế kỳ thi sát hạch chính thức không?',
      answer:
          'Không. Đây là ứng dụng ôn luyện và thi thử, kết quả trong app không có giá trị pháp lý. '
              'Bạn vẫn phải tham gia kỳ sát hạch do cơ quan có thẩm quyền tổ chức để được cấp giấy phép lái xe.',
    ),
    (
      question: 'Bộ câu hỏi lấy từ đâu?',
      answer:
          'Ứng dụng dùng bộ 600 câu hỏi sát hạch do Cục Cảnh sát giao thông ban hành. Đáp án là phương án được '
              'gạch chân trong bộ câu hỏi chính thức. Hãy đối chiếu với văn bản pháp luật hiện hành hoặc hướng dẫn '
              'của cơ sở đào tạo khi cần.',
    ),
    (
      question: 'Mỗi hạng thi bao nhiêu câu, bao lâu, đạt bao nhiêu?',
      answer:
          'Đến hết 28/02/2027: hạng B 30 câu/20 phút (đạt từ 27 câu), C1 35 câu/22 phút (32), '
              'C 40 câu/24 phút (36), D1, D2, D 45 câu/26 phút (41).\n\n'
              'Từ 01/03/2027 theo Thông tư 108/2026/TT-BCA: B 50 câu/33 phút (45), C1 60 câu/40 phút (54), '
              'C 70 câu/47 phút (63), D 80 câu/53 phút (72).\n\n'
              'Phòng thi trong app tự chọn cấu hình theo ngày hiện tại của máy.',
    ),
    (
      question: 'Câu điểm liệt là gì? Làm sai thì sao?',
      answer:
          'Là 60 câu về tình huống mất an toàn giao thông nghiêm trọng trong bộ 600 câu. Mỗi đề có ít nhất một '
              'câu điểm liệt. Sai hoặc bỏ trống câu này thì bài thi KHÔNG ĐẠT, dù các câu còn lại đúng hết.',
    ),
    (
      question: 'Kết quả ôn luyện của tôi được lưu ở đâu?',
      answer:
          'Phần Ôn luyện chấm điểm và lưu lịch sử, câu đánh dấu, tiến độ ngay trên máy của bạn, dùng được khi '
              'không có mạng. Xóa dữ liệu ứng dụng hoặc gỡ cài đặt sẽ làm mất các dữ liệu này.',
    ),
    (
      question: 'Thi đua một mình khác gì thi thử thường?',
      answer:
          'Thi đua một mình dùng đúng cách chấm của phòng thi bạn bè: số câu và thời gian như thi thật, '
              'sai câu điểm liệt là không đạt, và báo khi đúng dưới 50% số câu. Chơi một mình không cần '
              'đăng nhập, không giới hạn lượt và không bị khóa.',
    ),
    (
      question: 'Phòng thi bạn bè hoạt động thế nào?',
      answer:
          'Phòng thi online cùng một đề, tối đa 10 người, xếp hạng theo điểm rồi thời gian. Cần đăng nhập, '
              'mỗi ngày có 5 lượt, và nếu một lượt thi đúng dưới 50% số câu thì phòng bị khóa cho đến khi bạn '
              'đạt một bài thi thử. Tính năng này chưa mở vì cần máy chủ.',
    ),
  ];

  static const disclaimerPoints = <String>[
    'HocThiLaiXe.app là công cụ học tập và ôn luyện độc lập, KHÔNG phải ứng dụng chính thức của Cục Cảnh sát '
        'giao thông hay Bộ Công an.',
    'Kết quả thi thử chỉ mang tính tham khảo, không có giá trị thay thế kết quả sát hạch chính thức.',
    'Chúng tôi cố gắng cập nhật bộ câu hỏi theo quy định hiện hành, nhưng người dùng cần tự đối chiếu với '
        'văn bản pháp luật chính thức hoặc hướng dẫn của cơ sở đào tạo.',
    'Người dùng tự chịu trách nhiệm về hành vi tham gia giao thông thực tế của mình. Ứng dụng không chịu '
        'trách nhiệm cho thiệt hại phát sinh từ việc dựa vào thông tin trong app để điều khiển phương tiện.',
  ];

  static const termsPoints = <String>[
    'Không dùng ứng dụng để gian lận trong kỳ thi thật.',
    'Không can thiệp để thay đổi điểm số hay kết quả thi trong app.',
    'Không truy cập trái phép vào dữ liệu hoặc hệ thống của ứng dụng.',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ & Trách nhiệm')),
      body: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const _SectionTitle('Câu hỏi thường gặp', GlassColors.primary),
            for (final faq in faqs)
              GlassCard(
                margin: const EdgeInsets.only(bottom: 12),
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    iconColor: GlassColors.primary,
                    collapsedIconColor: Colors.white54,
                    title: Text(
                      faq.question,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedAlignment: Alignment.centerLeft,
                    children: [
                      Text(
                        faq.answer,
                        style: const TextStyle(color: Colors.white70, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            const _SectionTitle('Tuyên bố từ chối trách nhiệm', GlassColors.danger),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: GlassColors.danger),
                      SizedBox(width: 8),
                      Text(
                        'Lưu ý quan trọng',
                        style: TextStyle(
                          color: GlassColors.danger,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < disclaimerPoints.length; i++) ...[
                    Text(
                      '${i + 1}. ${disclaimerPoints[i]}',
                      style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 13),
                    ),
                    if (i < disclaimerPoints.length - 1) const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Điều khoản sử dụng', GlassColors.warning),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final point in termsPoints)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  ', style: TextStyle(color: Colors.white70)),
                          Expanded(
                            child: Text(
                              point,
                              style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        text,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
