import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/glass_theme.dart';
import '../../auth/screens/login_screen.dart';
import 'faq_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;
  bool _isOpeningLogin = false;

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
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

  Future<void> _signOut() async {
    final client = _client;
    if (client == null) return;
    setState(() => _isSigningOut = true);
    try {
      await client.auth.signOut();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đăng xuất tài khoản.')),
      );
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể đăng xuất. Vui lòng thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _client?.auth.currentUser;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Cá nhân',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          GlassCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Colors.blueGrey,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(
                user == null ? 'Khách' : 'Tài khoản học viên',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(user?.email ?? 'Chưa đăng nhập'),
            ),
          ),
          const SizedBox(height: 16),
          const GlassCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: GlassColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Lịch sử học, đồng bộ tiến độ và các chức năng tài khoản sẽ hiển thị khi dịch vụ tương ứng được hoàn thiện.',
                    style: TextStyle(color: GlassColors.neutral, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.help_outline, color: GlassColors.primary),
              title: const Text('Câu hỏi thường gặp & Trách nhiệm'),
              trailing: const Icon(Icons.chevron_right, color: Colors.white54),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FaqAndTermsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: user == null
                ? FilledButton.icon(
                    onPressed: _isOpeningLogin ? null : _openLogin,
                    icon: const Icon(Icons.login),
                    label: const Text('ĐĂNG NHẬP'),
                  )
                : OutlinedButton.icon(
                    onPressed: _isSigningOut ? null : _signOut,
                    icon: _isSigningOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.logout),
                    label: const Text('ĐĂNG XUẤT'),
                  ),
          ),
        ],
      ),
    );
  }
}
