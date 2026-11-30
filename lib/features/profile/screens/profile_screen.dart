import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _tapCount = 0;
  void _handleVersionTap() { _tapCount++; if (_tapCount >= 5) { _tapCount = 0; _showAdminDialog(); } }
  void _showAdminDialog() {
    final controller = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(backgroundColor: const Color(0xFF1E293B), title: const Text('Đăng nhập Quản trị', style: TextStyle(color: Colors.white)), content: TextField(controller: controller, obscureText: true, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Nhập Admin Key', labelStyle: TextStyle(color: Colors.white54))), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')), FilledButton(onPressed: () { Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chức năng Admin đã kích hoạt!'))); }, child: const Text('Xác nhận'))]));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Cá nhân', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)), const SizedBox(height: 24),
      GlassCard(child: ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.person, color: Colors.white)), title: const Text('Học viên', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('learner@hocthilaixe.app'))),
      const SizedBox(height: 24),
      GlassCard(margin: const EdgeInsets.only(bottom: 12), child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.history_edu, color: GlassColors.primary), title: const Text('Điểm thi gần nhất'), subtitle: const Text('Hạng B - 45/50 (Đạt)'), trailing: const Icon(Icons.chevron_right), onTap: () {})),
      GlassCard(margin: const EdgeInsets.only(bottom: 12), child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.folder_special, color: GlassColors.warning), title: const Text('Bộ nhớ 48h (Ghi bài)'), trailing: const Icon(Icons.chevron_right), onTap: () {})),
      const SizedBox(height: 40),
      Center(child: GestureDetector(onTap: _handleVersionTap, child: Text('HocThiLaiXe.app - Version 1.0.0', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 12)))),
    ]));
  }
}
