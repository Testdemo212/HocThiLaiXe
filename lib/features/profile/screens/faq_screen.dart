import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../commerce/pro_service.dart';
import '../../../core/layout.dart';
import '../../../core/legal_sources.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/url_opener.dart';
import '../../../core/widgets/common.dart';

/// Frequently asked questions, the legal sources the app relies on, the
/// disclaimer and the terms of use.
class FaqAndTermsScreen extends StatelessWidget {
  const FaqAndTermsScreen({super.key, this.opener = openExternal});

  /// Opens a legal document in the browser. Injectable for tests.
  final UrlOpener opener;

  static const faqs = <({String question, String answer})>[
    (
      question: 'App này có thay thế kỳ thi sát hạch chính thức không?',
      answer: 'Không. Đây là ứng dụng ôn luyện và thi thử, kết quả trong app không có giá trị pháp lý. '
          'Bạn vẫn phải tham gia kỳ sát hạch do cơ quan có thẩm quyền tổ chức để được cấp giấy phép lái xe.',
    ),
    (
      question: 'Bộ câu hỏi lấy từ đâu?',
      answer: 'Bộ 600 câu hỏi sát hạch lý thuyết do Cục Cảnh sát giao thông công bố (Công văn 2262/CSGT-P5). '
          'Câu hỏi, phương án và hình minh họa được tách từ bản PDF của bộ câu hỏi, không viết lại nội dung; '
          'đáp án là phương án được gạch chân trong bản đó. Hình minh họa chỉ được phóng to và làm sạch để '
          'dễ xem, nội dung hình không đổi. Nếu thấy khác bản chính thức, hãy báo lỗi trong mục Góp ý.',
    ),
    (
      question: 'Căn cứ pháp lý của app là gì?',
      answer: 'Công văn 2262/CSGT-P5 (bộ 600 câu, cấu trúc đề, câu điểm liệt), Thông tư 108/2026/TT-BCA '
          '(cấu trúc bài thi từ 01/03/2027) và Luật Trật tự, an toàn giao thông đường bộ 2024 (hạng giấy '
          'phép lái xe). Mở từng văn bản ở mục "Căn cứ pháp lý" bên dưới. Thông tin được rà soát ngày '
          '$legalReviewedOn; khi quy định thay đổi, văn bản chính thức là căn cứ cuối cùng.',
    ),
    (
      question: 'Mỗi hạng thi bao nhiêu câu, bao lâu, đạt bao nhiêu?',
      answer: 'Ứng dụng dành cho các hạng B, C1, C, D1, D2, D.\n\n'
          'Đến hết 28/02/2027 (Thông tư 12/2025/TT-BCA, Phụ lục IV mục A, phần II điểm 2.1 và điểm 3): B 30 câu/20 phút (đạt từ 27 câu), '
          'C1 35 câu/22 phút (32), '
          'C 40 câu/24 phút (36), D1, D2, D 45 câu/26 phút (41).\n\n'
          'Từ 01/03/2027 (Thông tư 108/2026/TT-BCA, Phụ lục III mục A, điểm 3.1 và phần III): B 50 câu/33 phút (45), C1 60 câu/40 phút (54), '
          'C 70 câu/47 phút (63), D1, D2, D 80 câu/53 phút (72). Mỗi câu 1 điểm.\n\n'
          'Phòng thi trong app tự chọn cấu hình theo ngày hiện tại của máy. Ứng dụng không làm tròn, '
          'không nới hay đổi các con số này.',
    ),
    (
      question: 'Câu điểm liệt là gì? Làm sai thì sao?',
      answer: 'Là 60 câu về tình huống mất an toàn giao thông nghiêm trọng trong bộ 600 câu. Mỗi đề sát hạch '
          'thật có một câu điểm liệt (Công văn 2262/CSGT-P5). Sai hoặc bỏ trống câu này thì bài thi '
          'KHÔNG ĐẠT, dù các câu còn lại đúng hết.\n\n'
          'Mỗi đề thi thử trong app cũng có đúng một câu điểm liệt.',
    ),
    (
      question: 'Đề thi thử có giống đề thật không?',
      answer: 'Số câu, thời gian làm bài và điểm đạt theo quy định của từng hạng. Đến hết 28/02/2027, đề '
          'trong app chia câu theo nhóm đúng Công văn 2262/CSGT-P5 (ví dụ hạng C1 35 câu: 10 câu quy '
          'định chung, 1 câu điểm liệt, 1 câu văn hóa, 2 câu kỹ thuật lái, 1 câu cấu tạo sửa chữa, '
          '10 câu biển báo, 10 câu sa hình). Cấu trúc từ 01/03/2027 chưa có văn bản hướng dẫn chia '
          'nhóm; tạm thời đề rút ngẫu nhiên từ 600 câu kèm một câu điểm liệt như cấu trúc hiện hành '
          'và sẽ cập nhật khi có văn bản.',
    ),
    (
      question: 'Ứng dụng có phần mô phỏng hay thi thực hành không?',
      answer: 'Không. Ứng dụng chỉ gồm phần lý thuyết 600 câu. Bài thi mô phỏng tình huống và thi thực hành '
          'lái xe bạn cần ôn theo hướng dẫn của cơ sở đào tạo.',
    ),
    (
      question: 'Có mẹo hay giải thích đáp án không?',
      answer: 'Hiện chưa có. Nếu bổ sung, phần này sẽ được ghi rõ là nội dung tham khảo do chúng tôi tự biên '
          'soạn, tách riêng khỏi bộ câu hỏi chính thức.',
    ),
    (
      question: 'Kết quả ôn luyện của tôi được lưu ở đâu?',
      answer: 'Phần Ôn luyện chấm điểm và lưu lịch sử, câu đánh dấu, tiến độ ngay trên máy của bạn, dùng được khi '
          'không có mạng. Nếu không đăng nhập, dữ liệu không gửi đi đâu. Nếu đăng nhập, tiến độ từng câu, '
          'câu đã lưu và hạng đang ôn được sao lưu vào tài khoản (Google Firebase) để cài lại máy vẫn lấy '
          'lại được; lịch sử điểm thi vẫn chỉ ở trên máy. Nút "Xóa dữ liệu ôn luyện trên máy" ở mục Cá nhân '
          'xóa cả dữ liệu trên máy lẫn bản sao lưu đó. Khi ứng dụng bị dừng đột ngột, một báo cáo lỗi kỹ thuật '
          '(loại máy, phiên bản Android, vị trí lỗi trong mã) được gửi qua Firebase Crashlytics để sửa lỗi; '
          'báo cáo không chứa câu trả lời hay tiến độ học của bạn.',
    ),
    (
      question: 'Xóa tài khoản thế nào?',
      answer: 'Vào Cá nhân → Tài khoản → Xóa tài khoản. Tài khoản và bản sao lưu trên máy chủ bị xóa vĩnh viễn; '
          'dữ liệu trên máy vẫn giữ cho đến khi bạn bấm "Xóa dữ liệu ôn luyện trên máy". Chính sách quyền riêng '
          'tư và cách xóa qua email: ${Brand.siteHost}',
    ),
    (
      question: 'Thi đua một mình khác gì thi thử thường?',
      answer:
          'Thi đua một mình dùng đúng cách chấm của phòng thi bạn bè: số câu và thời gian theo cấu trúc đề sát hạch, '
          'sai câu điểm liệt là không đạt, và báo khi đúng dưới 50% số câu. Cần đăng nhập; mỗi '
          'lần bắt đầu dùng 1 lượt mở phòng (miễn phí ${ProService.freeOpens} lượt, tính chung với phòng online; gói Pro không giới hạn).',
    ),
    (
      question: 'Phòng thi bạn bè hoạt động thế nào?',
      answer: 'Bạn bè cùng ôn một đề online, từ 2 đến 10 người cùng hạng; làm xong có thể nộp sớm, hết giờ bài tự nộp; '
          'người đạt xếp trước, rồi theo số câu đúng và thời gian, '
          'chỉ để cùng luyện tập. Cần đăng nhập; tạo phòng dùng 1 lượt mở phòng (vào phòng bạn bè không tốn lượt), '
          'tối đa 5 phòng mỗi ngày, và nếu đúng dưới 50% '
          'số câu thì phòng tạm khóa với bạn cho đến khi bạn đạt một bài thi thử. Chấm điểm giống thi thật '
          '(sai câu điểm liệt là không đạt); các luật còn lại chỉ là luật riêng của phòng trong app, '
          'không áp dụng cho kỳ sát hạch thật.',
    ),
  ];

  static const disclaimerPoints = <String>[
    '${Brand.name} là công cụ học tập và ôn luyện độc lập, KHÔNG phải ứng dụng chính thức của Cục Cảnh sát '
        'giao thông hay Bộ Công an.',
    'Kết quả thi thử chỉ mang tính tham khảo, không có giá trị thay thế kết quả sát hạch chính thức và không thay thế '
        'kết quả của bất kỳ cơ sở đào tạo, trung tâm sát hạch hay cơ quan nào.',
    'Ứng dụng không tự sửa luật, thể lệ, câu hỏi hay đáp án. Số câu, thời gian, điểm đạt và câu điểm liệt lấy đúng '
        'theo văn bản ở mục Căn cứ pháp lý, có ghi điều khoản và đường dẫn để bạn tự kiểm tra.',
    'Chúng tôi căn cứ vào các văn bản nêu ở mục Căn cứ pháp lý, rà soát ngày $legalReviewedOn. Quy định có thể '
        'thay đổi sau ngày đó; người dùng cần tự đối chiếu với văn bản chính thức hoặc hướng dẫn của cơ sở đào tạo.',
    'Câu hỏi, phương án và hình minh họa lấy từ bộ 600 câu của Cục Cảnh sát giao thông, app không sửa nội dung. '
        'Có thể còn sai sót khi tách dữ liệu; nếu khác bản chính thức thì bản chính thức được ưu tiên.',
    'Người dùng tự chịu trách nhiệm về hành vi tham gia giao thông thực tế của mình. Ứng dụng không chịu '
        'trách nhiệm cho thiệt hại phát sinh từ việc dựa vào thông tin trong app để điều khiển phương tiện.',
  ];

  static const termsPoints = <String>[
    'Ứng dụng chỉ dùng để ôn luyện trước kỳ sát hạch; điểm số trong app không được ghi nhận ở đâu.',
    'Không sửa đổi, phát hành lại ứng dụng dưới tên khác.',
    'Không truy cập trái phép vào dữ liệu hoặc hệ thống của ứng dụng.',
  ];

  Future<void> _open(BuildContext context, String url) async {
    final ok = await opener(Uri.parse(url));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được liên kết. Hãy thử lại sau.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ & Trách nhiệm')),
      body: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: ListView(
          padding: withBottomInset(context, const EdgeInsets.all(20)),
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
            const SizedBox(height: 8),
            const _SectionTitle('Căn cứ pháp lý', GlassColors.success),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final source in legalSources)
                    GlassTile(
                      icon: Icons.gavel_rounded,
                      color: GlassColors.success,
                      title: source.title,
                      subtitle: source.scope,
                      opensExternally: true,
                      onTap: () => _open(context, source.url),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                'Thông tin pháp lý rà soát ngày $legalReviewedOn. Liên kết mở trang của bên thứ ba; '
                'văn bản gốc do cơ quan ban hành là bản có giá trị.',
                style: TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.4),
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
