import 'package:flutter/material.dart';

import '../../../core/brand.dart';
import '../../commerce/pro_service.dart';
import '../../../core/layout.dart';
import '../../../core/theme/glass_theme.dart';

/// Date both documents below were last changed. Keep site/terms.html and
/// site/privacy.html in step.
const legalUpdated = '10/12/2026';

/// Terms of use (commercial) of the app.
const termsSections = <(String, String)>[
  (
    '1. Ứng dụng là gì',
    '${Brand.name} là công cụ ôn luyện lý thuyết sát hạch giấy phép lái xe do ${Brand.publisher} phát triển. '
        'Đây không phải ứng dụng chính thức của Cục Cảnh sát giao thông hay Bộ Công an và không thay thế kỳ sát hạch. '
        'Mọi điểm số, kết quả và thứ tự trong ứng dụng (kể cả phòng thi bạn bè) chỉ để tự luyện tập, '
        'không được ghi nhận ở bất kỳ đâu và không có giá trị như kết quả sát hạch. '
        'Ứng dụng không thay thế kết quả của bất kỳ cơ sở đào tạo, trung tâm sát hạch hay cơ quan nào. '
        'Câu hỏi lấy từ bộ câu hỏi do cơ quan nhà nước công bố; ứng dụng không sửa câu hỏi, đáp án, '
        'luật hay thể lệ sát hạch. Cấu trúc đề theo văn bản ghi trong mục FAQ & Trách nhiệm, kèm điều khoản và đường dẫn.',
  ),
  (
    '2. Tài khoản',
    'Không cần tài khoản để học và thi thử. Khi đăng nhập, bạn chịu trách nhiệm giữ mật khẩu và mọi hoạt động trên tài khoản của mình. '
        'Tên hiển thị trong phòng thi không được xúc phạm, mạo danh người khác hoặc chứa thông tin cá nhân của người khác.',
  ),
  (
    '3. Sử dụng đúng mục đích',
    '• Không dịch ngược, sửa đổi, đóng gói lại hoặc phát hành lại ứng dụng dưới tên khác.\n'
        '• Không dò tìm lỗ hổng, tấn công hoặc làm quá tải máy chủ; không truy cập dữ liệu không thuộc tài khoản của mình.\n'
        '• Không thu thập thông tin của người dùng khác.\n'
        'Tài khoản dùng sai mục đích có thể bị tạm khóa hoặc xóa để bảo vệ những người dùng khác.',
  ),
  (
    '4. Quyền sở hữu',
    'Mã nguồn, giao diện, tên ${Brand.name} và logo ${Brand.publisher} thuộc ${Brand.publisher}. '
        'Văn bản pháp luật và bộ câu hỏi là thông tin do cơ quan nhà nước công bố; ứng dụng không nhận quyền sở hữu đối với các nội dung đó.',
  ),
  (
    '5. Miễn phí và gói Pro',
    'Học, thi thử và tra cứu miễn phí, không cần tài khoản. Thi đua một mình và phòng thi bạn bè cần đăng nhập; '
        'mỗi tài khoản được mở phòng miễn phí ${ProService.freeOpens} lần (tính chung cả hai), vào phòng của bạn bè không tốn lượt. '
        'Câu đã lưu và bài học tự xóa sau 48 giờ. Gói Pro mở phòng không giới hạn và giữ câu đã lưu, bài học tới khi bạn xóa. '
        'Hiện ứng dụng đang thử nghiệm và không thu phí: gói Pro chỉ được mở miễn phí khi bạn liên hệ. '
        'Nếu sau này bán gói Pro, giá và thời hạn được công bố trước khi mua và điều khoản này được cập nhật. '
        'Ứng dụng không thu phí đối với văn bản pháp luật hay bộ câu hỏi của cơ quan nhà nước.',
  ),
  (
    '6. Giới hạn trách nhiệm',
    'Chúng tôi cập nhật nội dung theo văn bản pháp luật mới nhất tìm được, nhưng không bảo đảm kết quả thi của bạn. '
        'Khi văn bản thay đổi, nội dung có thể chưa kịp cập nhật: hãy đối chiếu văn bản chính thức và thông báo của nơi tổ chức sát hạch.',
  ),
  (
    '7. Thay đổi điều khoản',
    'Khi điều khoản thay đổi, ngày cập nhật bên dưới sẽ đổi và thay đổi quan trọng được thông báo trong ứng dụng. '
        'Tiếp tục sử dụng sau đó nghĩa là bạn đồng ý với điều khoản mới.',
  ),
  (
    '8. Luật áp dụng và liên hệ',
    'Điều khoản này áp dụng pháp luật Việt Nam. Mọi thắc mắc, khiếu nại gửi tới ${Brand.supportEmail}.',
  ),
];

/// Privacy policy: what is kept, where, and for how long.
const privacySections = <(String, String)>[
  (
    '1. Không đăng nhập',
    'Học, thi thử, thi đua một mình, câu đã lưu, bài học của tôi và lịch sử thi chỉ lưu trên điện thoại của bạn, không gửi đi. '
        'Ứng dụng không cho hệ điều hành sao lưu dữ liệu này lên đám mây.',
  ),
  (
    '2. Khi đăng nhập',
    '• Tài khoản: email hoặc tài khoản Google và mã tài khoản, do Google Firebase Authentication quản lý.\n'
        '• Sao lưu: hạng đang ôn, thống kê từng câu và bài học của bạn (tên bài, ghi chú, số câu), lưu trên Google Cloud Firestore. '
        'Bản miễn phí: bài học và câu đã lưu tự xóa sau 48 giờ; gói Pro giữ tới khi bạn xóa. '
        'Chỉ chính tài khoản của bạn đọc và sửa được; máy chủ chặn mọi tài khoản khác.\n'
        '• Phòng thi bạn bè: tên hiển thị bạn tự đặt (không bao giờ lấy từ email), mã phòng và kết quả trong phòng; chỉ người trong phòng xem được.\n'
        '• Gói và lượt: số lượt mở phòng miễn phí đã dùng và thời hạn gói Pro của tài khoản; chỉ bạn và quản trị viên xem được.',
  ),
  (
    '3. Bảo vệ ứng dụng',
    'Ứng dụng dùng Firebase App Check (Google Play Integrity, Apple DeviceCheck) để máy chủ nhận ra yêu cầu đến từ bản ứng dụng chính hãng. '
        'Báo cáo lỗi kỹ thuật (Firebase Crashlytics) không chứa câu trả lời, tiến độ hay email.',
  ),
  (
    '4. Không bán, không quảng cáo',
    'Chúng tôi không mua bán dữ liệu cá nhân, không dùng dữ liệu để quảng cáo và không chia sẻ cho bên thứ ba ngoài Google Firebase '
        '(đơn vị xử lý dữ liệu cho chúng tôi).',
  ),
  (
    '5. Lưu bao lâu, xóa thế nào',
    'Dữ liệu tài khoản giữ đến khi bạn bấm "Xóa tài khoản" trong mục Cá nhân: bản sao lưu, bài học và tài khoản bị xóa ngay. '
        'Tên hiển thị và kết quả trong một phòng thi còn lại trong phòng đó tới khi trưởng phòng hủy phòng. '
        'Bộ đếm lượt mở phòng miễn phí (chỉ gồm mã tài khoản và một con số) được giữ lại để lượt miễn phí không bị dùng lại. '
        'Dữ liệu trên máy xóa bằng nút "Xóa dữ liệu ôn luyện trên máy" hoặc khi gỡ ứng dụng.',
  ),
  (
    '6. Quyền của bạn',
    'Theo Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15 (hiệu lực từ 01/01/2026), bạn có quyền được biết, đồng ý hoặc rút lại đồng ý, '
        'xem, sửa, yêu cầu xóa và hạn chế xử lý dữ liệu cá nhân của mình. Gửi yêu cầu tới ${Brand.supportEmail}.',
  ),
];

/// "Điều khoản sử dụng" and "Chính sách quyền riêng tư".
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, this.initialTab = 0});
  final int initialTab;

  Widget _list(BuildContext context, List<(String, String)> sections) => ListView(
        padding: withBottomInset(context, const EdgeInsets.all(16)),
        children: [
          for (final (title, body) in sections) ...[
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            const SizedBox(height: 4),
            Text(body, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 14),
          ],
          Text(
            '${Brand.name} · ${Brand.publisherLine} · Cập nhật $legalUpdated',
            style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Điều khoản & quyền riêng tư'),
            bottom: const TabBar(tabs: [Tab(text: 'Điều khoản sử dụng'), Tab(text: 'Quyền riêng tư')]),
          ),
          body: TabBarView(children: [_list(context, termsSections), _list(context, privacySections)]),
        ),
      ),
    );
  }
}
