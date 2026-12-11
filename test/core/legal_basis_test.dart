import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/legal_sources.dart';

void main() {
  test('cites TT 12/2025 until 28/02/2027 and TT 108/2026 from 01/03/2027', () {
    final before = examLegalBasis(DateTime(2027, 2, 28, 23, 59));
    expect(before, contains('Thông tư 12/2025/TT-BCA, Phụ lục IV mục A'));
    expect(before, contains('Công văn 2262/CSGT-P5'));
    final after = examLegalBasis(DateTime(2027, 3, 1));
    expect(after, contains('Thông tư 108/2026/TT-BCA, Phụ lục III mục A'));
    expect(after, isNot(contains('Thông tư 12/2025')));
  });
}
