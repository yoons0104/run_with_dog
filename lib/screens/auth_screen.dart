import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/storage_service.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);

  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _tab.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(bool isSignUp) async {
    final email = _emailCtrl.text.trim();
    final pw = _pwCtrl.text;
    if (email.isEmpty || pw.isEmpty) {
      setState(() => _error = '이메일과 비밀번호를 입력해주세요');
      return;
    }
    setState(() { _loading = true; _error = null; });

    final err = isSignUp
        ? await SupabaseService.signUp(email, pw)
        : await SupabaseService.signIn(email, pw);

    if (!mounted) return;

    if (err != null) {
      setState(() { _error = _localizeError(err); _loading = false; });
      return;
    }

    // 로그인 성공 → 로컬 기록 동기화
    final profile = await StorageService.loadProfile();
    if (profile != null) {
      await SupabaseService.syncProfile(profile);
    }
    final history = await StorageService.loadHistory();
    await SupabaseService.syncAllRuns(history);

    if (mounted) Navigator.pop(context, true); // true = 로그인됨
  }

  String _localizeError(String msg) {
    if (msg.contains('Invalid login')) return '이메일 또는 비밀번호가 올바르지 않습니다';
    if (msg.contains('already registered')) return '이미 가입된 이메일입니다';
    if (msg.contains('Password should')) return '비밀번호는 6자 이상이어야 합니다';
    if (msg.contains('Unable to validate')) return '이메일 형식을 확인해주세요';
    return msg;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            // 헤더
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: const Text('← 취소',
                        style: TextStyle(
                            color: _kYellow,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ),
                  const Expanded(
                    child: Text('계정 연동',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 60),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // 탭
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: _kCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tab,
                indicator: BoxDecoration(
                  color: _kYellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                labelColor: _kBg,
                unselectedLabelColor: _kGrey,
                labelStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
                dividerColor: Colors.transparent,
                tabs: const [Tab(text: '로그인'), Tab(text: '회원가입')],
              ),
            ),
            const SizedBox(height: 8),
            // 설명
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _kCard,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Text('☁️', style: TextStyle(fontSize: 20)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '로그인하면 러닝 기록이 클라우드에 저장되고\n전국 랭킹을 볼 수 있어요!',
                        style: TextStyle(color: _kGrey, fontSize: 13, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 폼
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _AuthForm(
                    emailCtrl: _emailCtrl,
                    pwCtrl: _pwCtrl,
                    loading: _loading,
                    error: _error,
                    submitLabel: '로그인',
                    onSubmit: () => _submit(false),
                  ),
                  _AuthForm(
                    emailCtrl: _emailCtrl,
                    pwCtrl: _pwCtrl,
                    loading: _loading,
                    error: _error,
                    submitLabel: '회원가입',
                    onSubmit: () => _submit(true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthForm extends StatelessWidget {
  final TextEditingController emailCtrl;
  final TextEditingController pwCtrl;
  final bool loading;
  final String? error;
  final String submitLabel;
  final VoidCallback onSubmit;

  const _AuthForm({
    required this.emailCtrl,
    required this.pwCtrl,
    required this.loading,
    required this.error,
    required this.submitLabel,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('이메일',
              style: TextStyle(color: _kGrey, fontSize: 13, letterSpacing: 1)),
          const SizedBox(height: 8),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: _inputDeco('example@email.com'),
          ),
          const SizedBox(height: 16),
          const Text('비밀번호',
              style: TextStyle(color: _kGrey, fontSize: 13, letterSpacing: 1)),
          const SizedBox(height: 8),
          TextField(
            controller: pwCtrl,
            obscureText: true,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: _inputDeco('6자 이상'),
            onSubmitted: (_) => onSubmit(),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFe94560).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFe94560), width: 1),
              ),
              child: Text(error!,
                  style: const TextStyle(
                      color: Color(0xFFe94560), fontSize: 13)),
            ),
          ],
          const SizedBox(height: 28),
          GestureDetector(
            onTap: loading ? null : onSubmit,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: loading ? _kGrey : _kYellow,
                borderRadius: BorderRadius.circular(32),
              ),
              alignment: Alignment.center,
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: _kBg),
                    )
                  : Text(
                      submitLabel,
                      style: const TextStyle(
                          color: _kBg,
                          fontSize: 17,
                          fontWeight: FontWeight.w800),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _kGrey),
        filled: true,
        fillColor: _kCard,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      );
}
