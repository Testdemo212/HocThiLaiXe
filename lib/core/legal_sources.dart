/// Date the legal information in the app was last checked against the sources
/// below. Update it whenever [legalSources] or the exam rules are reviewed.
const legalReviewedOn = '10/12/2026';

/// Link to Thông tư 108/2026/TT-BCA on Thư viện Pháp luật.
const thongTu108Url = 'https://thuvienphapluat.vn/documents/law.aspx?id=k%3DpBME56Y3Tn';

/// A legal document the app relies on, shown in the FAQ so users can check the
/// original. Keep [scope] to what the app really takes from the document.
class LegalSource {
  const LegalSource({required this.title, required this.scope, required this.url});

  final String title;
  final String scope;
  final String url;
}

const legalSources = <LegalSource>[
  LegalSource(
    title: 'Công văn số 2262/CSGT-P5 của Cục Cảnh sát giao thông',
    scope: 'Bộ 600 câu hỏi sát hạch lý thuyết, cấu trúc đề từng hạng và quy tắc câu điểm liệt.',
    url: 'https://cdn.thuvienphapluat.vn/phap-luat/2022-2/LVPD/nam-2025/cong-van-2262.pdf',
  ),
  LegalSource(
    title: 'Thông tư 12/2025/TT-BCA của Bộ Công an',
    scope: 'Số câu, thời gian làm bài, câu điểm liệt và điểm đạt của bài sát hạch lý thuyết hạng B, C1, C, D1, D2, D '
        'đến hết 28/02/2027 (Phụ lục IV, mục A, phần II điểm 2.1, 2.2 và điểm 3; mục này được Điều 41 '
        'Thông tư 108/2026/TT-BCA giữ hiệu lực đến ngày đó).',
    url: 'https://storage-vnportal.vnpt.vn/gov-bpc/3167/Images/document/Thong%20tu%2012.2025.TT.BCA.pdf',
  ),
  LegalSource(
    title: 'Thông tư 108/2026/TT-BCA của Bộ Công an',
    scope: 'Số câu, thời gian làm bài (Phụ lục III, mục A, điểm 3.1) và điểm đạt tối thiểu '
        '(Phụ lục III, mục A, phần III) của bài sát hạch lý thuyết hạng B, C1, C, D1, D2, D từ 01/03/2027.',
    url: thongTu108Url,
  ),
  LegalSource(
    title: 'Luật Trật tự, an toàn giao thông đường bộ 2024 (số 36/2024/QH15)',
    scope: 'Các hạng giấy phép lái xe; ứng dụng dành cho hạng B, C1, C, D1, D2, D.',
    url: 'https://hethongphapluat.com/luat-trat-tu-an-toan-giao-thong-duong-bo-2024/khoan-1-dieu-57',
  ),
  LegalSource(
    title: 'Trang của Cục Cảnh sát giao thông (csgt.vn)',
    scope: 'Nơi đối chiếu thông báo và văn bản mới nhất khi quy định thay đổi.',
    url: 'https://www.csgt.vn',
  ),
];

/// The legal basis of the exam numbers (questions, minutes, pass score) and of
/// the question bank and critical questions in force on [now]. Shown next to
/// every exam so the learner always sees which text the app applies.
String examLegalBasis(DateTime now) {
  const bank = 'Bộ 600 câu hỏi và 60 câu điểm liệt: Công văn 2262/CSGT-P5.';
  if (now.isBefore(DateTime(2027, 3, 1))) {
    return 'Căn cứ: số câu, thời gian, điểm đạt theo Thông tư 12/2025/TT-BCA, Phụ lục IV mục A '
        '(giữ hiệu lực đến hết 28/02/2027 theo Thông tư 108/2026/TT-BCA). $bank';
  }
  return 'Căn cứ: số câu, thời gian, điểm đạt theo Thông tư 108/2026/TT-BCA, Phụ lục III mục A. $bank';
}
