import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/utilities/logic/exam_structure_config.dart';

const _fullResponse = '''
[
  {"key": "license_C1_questions_legacy", "value": "35"},
  {"key": "license_C1_duration_legacy", "value": "22"},
  {"key": "license_C1_pass_legacy", "value": "32"},
  {"key": "license_C1_questions_supported", "value": "60"},
  {"key": "license_C1_duration_supported", "value": "40"},
  {"key": "license_C1_pass_supported", "value": "54"},
  {"key": "license_D2_questions_legacy", "value": "45"},
  {"key": "license_D2_duration_legacy", "value": "26"},
  {"key": "license_D2_pass_legacy", "value": "41"}
]
''';

void main() {
  group('parseExamStructures', () {
    test('groups rows by licence and period', () {
      final rows = parseExamStructures(_fullResponse);
      expect(rows.map((r) => r.licenseCode), ['C1', 'D2']);

      final c1 = rows.first;
      expect(c1.legacy, isNotNull);
      expect(c1.legacy!.questionCount, 35);
      expect(c1.legacy!.durationMinutes, 22);
      expect(c1.legacy!.passScore, 32);
      expect(c1.supported, isNotNull);
      expect(c1.supported!.questionCount, 60);
    });

    test('keeps the app\'s own licence order (C1, C, D1, D2, D), skipping absent ones', () {
      final rows = parseExamStructures(_fullResponse);
      expect(rows.map((r) => r.licenseCode), ['C1', 'D2']);
    });

    test('a licence with only one period populated leaves the other null', () {
      final rows = parseExamStructures(_fullResponse);
      final d2 = rows.firstWhere((r) => r.licenseCode == 'D2');
      expect(d2.legacy, isNotNull);
      expect(d2.supported, isNull);
    });

    test('hạng B rows are not recognised even if present (app dropped hạng B)', () {
      final rows = parseExamStructures('''
        [{"key": "license_B_questions_legacy", "value": "30"}]
      ''');
      expect(rows, isEmpty);
    });

    test('a row missing one of its three fields is dropped, not guessed', () {
      final rows = parseExamStructures('''
        [
          {"key": "license_C_questions_legacy", "value": "40"},
          {"key": "license_C_duration_legacy", "value": "24"}
        ]
      ''');
      expect(rows.single.legacy, isNull);
    });

    test('an unparsable number is skipped rather than thrown', () {
      final rows = parseExamStructures('''
        [
          {"key": "license_C_questions_legacy", "value": "không phải số"},
          {"key": "license_C_duration_legacy", "value": "24"},
          {"key": "license_C_pass_legacy", "value": "36"}
        ]
      ''');
      expect(rows.single.legacy, isNull);
    });

    test('an unrelated config key is ignored', () {
      final rows = parseExamStructures('''
        [{"key": "some_other_setting", "value": "true"}]
      ''');
      expect(rows, isEmpty);
    });

    test('malformed JSON gives an empty list instead of throwing', () {
      expect(parseExamStructures('không phải JSON'), isEmpty);
      expect(parseExamStructures('{"not": "a list"}'), isEmpty);
    });

    test('an empty list gives an empty result', () {
      expect(parseExamStructures('[]'), isEmpty);
    });
  });

  group('ExamStructureRepository', () {
    test('load() builds the right URL and headers, and parses the response', () async {
      Uri? capturedUri;
      Map<String, String>? capturedHeaders;
      final repository = ExamStructureRepository(
        fetcher: (uri, headers) async {
          capturedUri = uri;
          capturedHeaders = headers;
          return _fullResponse;
        },
      );

      final rows = await repository.load();

      expect(rows.map((r) => r.licenseCode), ['C1', 'D2']);
      expect(capturedUri!.path, '/rest/v1/app_configs');
      expect(capturedUri!.queryParameters['key'], 'like.license_*');
      expect(capturedHeaders!['apikey'], isNotEmpty);
      expect(capturedHeaders!['Authorization'], contains(capturedHeaders!['apikey']!));
    });

    test('a thrown fetch error (e.g. network/HTTP failure) propagates to the caller', () {
      final repository = ExamStructureRepository(
        fetcher: (uri, headers) async => throw const ExamStructureUnavailable(),
      );
      expect(repository.load(), throwsA(isA<ExamStructureUnavailable>()));
    });
  });
}
