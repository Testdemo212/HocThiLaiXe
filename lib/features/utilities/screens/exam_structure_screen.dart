import 'package:flutter/material.dart';

import '../../../core/layout.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/common.dart';
import '../logic/exam_structure_config.dart';

/// Read-only reference: exam structure (số câu, thời gian, điểm đạt) per
/// licence, today's and from 01/03/2027, read live from Supabase so a legal
/// update can reach this screen without an app release. The exam itself never
/// reads this — it keeps using its own already-verified values — so nothing
/// here can change how an exam is graded, only what this screen displays.
class ExamStructureScreen extends StatefulWidget {
  const ExamStructureScreen({super.key, this.repository});

  final ExamStructureRepository? repository;

  @override
  State<ExamStructureScreen> createState() => _ExamStructureScreenState();
}

class _ExamStructureScreenState extends State<ExamStructureScreen> {
  late final ExamStructureRepository _repository = widget.repository ?? ExamStructureRepository();
  late Future<List<LicenseExamStructure>> _future;

  @override
  void initState() {
    super.initState();
    _future = _start();
  }

  Future<List<LicenseExamStructure>> _start() {
    final future = _repository.load();
    future.ignore();
    return future;
  }

  void _reload() => setState(() => _future = _start());

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Cấu trúc đề thi'), backgroundColor: Colors.transparent),
        body: FutureBuilder<List<LicenseExamStructure>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: Text('Đang tải…'));
            }
            if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 40, color: GlassColors.neutral),
                      const SizedBox(height: 12),
                      const Text(
                        'Không tải được dữ liệu. Số câu, thời gian, điểm đạt trong mục Ôn luyện vẫn '
                        'dùng được bình thường — mục này chỉ là bảng tra cứu thêm.',
                        textAlign: TextAlign.center,
                        style: TextStyle(height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton(onPressed: _reload, child: const Text('Thử lại')),
                    ],
                  ),
                ),
              );
            }
            final rows = snapshot.data!;
            return ListView(
              padding: withBottomInset(context, const EdgeInsets.all(16)),
              children: [
                const Text(
                  'Hiện hành (tới 28/02/2027) theo Thông tư 12/2025/TT-BCA, Phụ lục IV mục A. '
                  'Từ 01/03/2027 theo Thông tư 108/2026/TT-BCA, Phụ lục III mục A.',
                  style: TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 16),
                for (final row in rows) ...[
                  _LicenseCard(row: row),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LicenseCard extends StatelessWidget {
  const _LicenseCard({required this.row});
  final LicenseExamStructure row;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hạng ${row.licenseCode}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          _StructureRow(label: 'Hiện hành', values: row.legacy),
          const Divider(height: 20),
          _StructureRow(label: 'Từ 01/03/2027', values: row.supported),
        ],
      ),
    );
  }
}

class _StructureRow extends StatelessWidget {
  const _StructureRow({required this.label, required this.values});
  final String label;
  final ExamStructureValues? values;

  @override
  Widget build(BuildContext context) {
    final v = values;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(label, style: const TextStyle(color: GlassColors.neutral, fontSize: 13)),
        ),
        Expanded(
          child: Text(
            v == null
                ? 'Chưa có dữ liệu'
                : '${v.questionCount} câu · ${v.durationMinutes} phút · đạt từ ${v.passScore} câu',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
