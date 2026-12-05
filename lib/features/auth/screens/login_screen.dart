import 'package:flutter/material.dart';
import '../../../core/brand.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/brand_hero.dart';
import '../data/auth_messages.dart';
import '../data/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final outcome = _isSignUp
        ? await AuthService.instance.signUpWithEmail(email, password)
        : await AuthService.instance.signInWithEmail(email, password);
    await _finish(outcome);
  }

  Future<void> _handleGoogle() async {
    setState(() => _isLoading = true);
    await _finish(await AuthService.instance.signInWithGoogle());
  }

  Future<void> _finish(AuthOutcome outcome) async {
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (outcome.cancelled) return;
    if (!outcome.ok) {
      final message = outcome.message ?? 'Không thể đăng nhập.';
      final showDetailAction = message == genericAuthErrorMessage && outcome.debugDetail != null;
      _showMessage(message, detail: showDetailAction ? outcome.debugDetail : null);
      return;
    }
    if (outcome.note != null) _showMessage(outcome.note!);
    Navigator.of(context).pop(true);
  }

  /// Shows [message] as a plain snackbar. When [detail] is given (an
  /// unrecognised error), the snackbar also carries a small "Chi tiết" action
  /// that opens the raw technical text in a dialog — kept out of the main
  /// message so an ordinary failure never looks like a crash dump.
  void _showMessage(String message, {String? detail}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: detail == null
            ? null
            : SnackBarAction(label: 'Chi tiết', onPressed: () => _showDetail(detail)),
      ),
    );
  }

  void _showDetail(String detail) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thông tin kỹ thuật'),
        content: SelectableText(detail),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_isSignUp ? 'Tạo tài khoản' : 'Đăng nhập'),
        backgroundColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandBadge(size: 64)),
                    const SizedBox(height: 14),
                    Text(
                      _isSignUp ? 'Tạo tài khoản ${Brand.name}' : 'Đăng nhập ${Brand.name}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                          return 'Nhập địa chỉ email hợp lệ.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: _isSignUp
                          ? const [AutofillHints.newPassword]
                          : const [AutofillHints.password],
                      onFieldSubmitted: (_) => _isLoading ? null : _handleAuth(),
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                        ),
                      ),
                      validator: (value) {
                        final password = value ?? '';
                        if (password.length < 6) return 'Mật khẩu phải có ít nhất 6 ký tự.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _handleAuth,
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(_isSignUp ? 'ĐĂNG KÝ' : 'ĐĂNG NHẬP'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _handleGoogle,
                        icon: const Icon(Icons.account_circle_outlined),
                        label: const Text('TIẾP TỤC VỚI GOOGLE'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _isLoading ? null : () => setState(() => _isSignUp = !_isSignUp),
                      child: Text(_isSignUp
                          ? 'Đã có tài khoản? Đăng nhập'
                          : 'Chưa có tài khoản? Đăng ký'),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Học, thi thử và thi đua một mình không cần tài khoản. Đăng nhập để sao lưu tiến độ và vào phòng thi cùng bạn bè.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
