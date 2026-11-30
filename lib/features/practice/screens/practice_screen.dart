import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.assignment_turned_in, size: 80, color: GlassColors.primary),
      const SizedBox(height: 24),
      const Text('Thi Thử Lý Thuyết', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      const Text('Chọn hạng bằng để bắt đầu (50, 60, 70, 80 câu)', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 32),
      FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: GlassColors.primary, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)), onPressed: () {}, icon: const Icon(Icons.play_arrow), label: const Text('BẮT ĐẦU THI', style: TextStyle(fontWeight: FontWeight.bold))),
      const SizedBox(height: 40),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: GlassCard(opacity: 0.15, child: const Text('Lưu ý: Kết quả thi thử KHÔNG CÓ giá trị pháp lý thay thế kỳ sát hạch chính thức của CSGT.', style: TextStyle(fontSize: 12, color: GlassColors.warning), textAlign: TextAlign.center))),
    ])));
  }
}
