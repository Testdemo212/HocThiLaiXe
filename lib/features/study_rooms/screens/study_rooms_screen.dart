import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/glass_theme.dart';
import '../../auth/screens/login_screen.dart';

class StudyRoomsScreen extends StatefulWidget {
  const StudyRoomsScreen({super.key});

  @override
  State<StudyRoomsScreen> createState() => _StudyRoomsScreenState();
}

class _StudyRoomsScreenState extends State<StudyRoomsScreen> {
  bool _isOpeningLogin = false;

  bool get _isAuthenticated {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _openLogin() async {
    if (_isOpeningLogin) return;
    _isOpeningLogin = true;
    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } finally {
      _isOpeningLogin = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final authenticated = _isAuthenticated;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Lớp Thi Đua',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            'Không gian học nhóm và thi thử cùng bạn bè.',
            style: TextStyle(color: GlassColors.neutral),
          ),
          const SizedBox(height: 22),
          GlassCard(
            opacity: 0.14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      authenticated ? Icons.groups : Icons.lock_outline,
                      color: GlassColors.primary,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        authenticated ? 'Phòng học nhóm' : 'Đăng nhập để sử dụng phòng học',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  authenticated
                      ? 'Chức năng tạo phòng, tham gia phòng và đồng bộ thành viên chưa được kết nối với dịch vụ phòng học. Hiện chưa có phòng hoạt động thực tế.'
                      : 'Bạn vẫn có thể sử dụng Bài học và Ôn luyện mà không cần đăng nhập. Đăng nhập chỉ cần thiết khi sử dụng tính năng phòng học nhóm.',
                  style: const TextStyle(color: GlassColors.neutral, height: 1.45),
                ),
                if (!authenticated) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isOpeningLogin ? null : _openLogin,
                      icon: const Icon(Icons.login),
                      label: const Text('ĐĂNG NHẬP'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
