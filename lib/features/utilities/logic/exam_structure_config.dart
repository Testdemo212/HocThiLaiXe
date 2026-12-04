import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/supabase_config.dart';

/// Number of questions, duration and pass score for one exam structure.
class ExamStructureValues {
  const ExamStructureValues({
    required this.questionCount,
    required this.durationMinutes,
    required this.passScore,
  });

  final int questionCount;
  final int durationMinutes;
  final int passScore;
}

/// Both structures the app can show for one licence: the one in force today
/// ([legacy]) and the one that takes over on 01/03/2027 ([supported]). Either
/// can be null if the backend is missing that row — the screen shows "chưa
/// có dữ liệu" for that half rather than guessing.
class LicenseExamStructure {
  const LicenseExamStructure({
    required this.licenseCode,
    required this.legacy,
    required this.supported,
  });

  final String licenseCode;
  final ExamStructureValues? legacy;
  final ExamStructureValues? supported;
}

/// Same order the app itself studies licences in
/// (see PracticeExamConfig.licenseCodes) — hạng B stays out on purpose.
const examStructureLicenseOrder = <String>['C1', 'C', 'D1', 'D2', 'D'];

class ExamStructureUnavailable implements Exception {
  const ExamStructureUnavailable();
}

/// Fetches a URL with the given headers and returns the response body, or
/// throws on anything but a 200. Swapped out in tests.
typedef ConfigFetcher = Future<String> Function(Uri uri, Map<String, String> headers);

Future<String> httpConfigFetcher(Uri uri, Map<String, String> headers) async {
  final response = await http.get(uri, headers: headers);
  if (response.statusCode != 200) throw const ExamStructureUnavailable();
  return response.body;
}

/// Reads `license_<CODE>_<field>_<period>` rows out of Supabase's
/// `app_configs` table — the live, remotely-updatable mirror of
/// PracticeExamConfig.legacy/.supported, so a law change (như TT 108/2026 kế
/// tiếp TT 12/2025) can be reflected here without an app release. The app's
/// own exam logic does not read this: it keeps using its already-verified,
/// bundled values, so a bad row here cannot change how an exam is graded —
/// only this read-only reference screen.
class ExamStructureRepository {
  ExamStructureRepository({ConfigFetcher? fetcher}) : _fetch = fetcher ?? httpConfigFetcher;

  final ConfigFetcher _fetch;

  Future<List<LicenseExamStructure>> load() async {
    final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/app_configs').replace(
      queryParameters: const {'select': 'key,value', 'key': 'like.license_*'},
    );
    final body = await _fetch(uri, const {
      'apikey': SupabaseConfig.publishableKey,
      'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
    });
    return parseExamStructures(body);
  }
}

final _keyPattern = RegExp(r'^license_([A-Z0-9]+)_(questions|duration|pass)_(legacy|supported)$');

/// Parses the raw `[{"key": "...", "value": "..."}, ...]` REST response.
/// Unknown keys, unparsable numbers and a malformed body are skipped rather
/// than thrown: a stray config row elsewhere must never blank this whole
/// screen.
List<LicenseExamStructure> parseExamStructures(String responseBody) {
  final Map<String, Map<String, Map<String, int>>> byLicense = {};
  late final List<dynamic> rows;
  try {
    rows = jsonDecode(responseBody) as List<dynamic>;
  } catch (_) {
    return const [];
  }
  for (final row in rows) {
    if (row is! Map) continue;
    final key = row['key'];
    final value = row['value'];
    if (key is! String || value is! String) continue;
    final match = _keyPattern.firstMatch(key);
    if (match == null) continue;
    final number = int.tryParse(value);
    if (number == null) continue;
    final license = match.group(1)!;
    final field = match.group(2)!;
    final period = match.group(3)!;
    (byLicense[license] ??= {})[period] ??= {};
    byLicense[license]![period]![field] = number;
  }

  ExamStructureValues? valuesFor(String license, String period) {
    final fields = byLicense[license]?[period];
    if (fields == null) return null;
    final questions = fields['questions'];
    final duration = fields['duration'];
    final pass = fields['pass'];
    if (questions == null || duration == null || pass == null) return null;
    return ExamStructureValues(questionCount: questions, durationMinutes: duration, passScore: pass);
  }

  return [
    for (final license in examStructureLicenseOrder)
      if (byLicense.containsKey(license))
        LicenseExamStructure(
          licenseCode: license,
          legacy: valuesFor(license, 'legacy'),
          supported: valuesFor(license, 'supported'),
        ),
  ];
}
