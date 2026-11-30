import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Lộ trình ôn tập', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const SizedBox(height: 24),
      GlassCard(opacity: 0.15, child: Row(children: [const Icon(Icons.info_outline, color: GlassColors.warning, size: 28), const SizedBox(width: 12), Expanded(child: Text('Bộ 600 câu hỏi chuẩn CSGT (Cập nhật 2026).', style: TextStyle(color: Colors.white.withValues(alpha: 0.9))))])),
      const SizedBox(height: 20),
      ...List.generate(6, (index) => GlassCard(margin: const EdgeInsets.only(bottom: 16), child: ListTile(leading: CircleAvatar(backgroundColor: GlassColors.primary.withValues(alpha: 0.2), child: Text('${index + 1}', style: const TextStyle(color: GlassColors.primary, fontWeight: FontWeight.bold))), title: Text('Chương ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('Quy định chung & kỹ thuật lái xe'), trailing: const Icon(Icons.chevron_right), onTap: () {}))),
    ]));
  }
}
