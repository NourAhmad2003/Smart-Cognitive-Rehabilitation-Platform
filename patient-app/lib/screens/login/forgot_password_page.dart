import 'package:flutter/material.dart';

import '../../services/patient_api.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _requested = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      _show('أدخلي بريدًا إلكترونيًا بصيغة صحيحة', Colors.orange);
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await PatientApi.instance.requestPasswordReset(email);
      if (!mounted) return;
      setState(() => _requested = true);
      final developmentCode = result['developmentCode']?.toString();
      if (developmentCode != null) _code.text = developmentCode;
      final message = result['message']?.toString() ?? 'تحققي من بريدك الإلكتروني.';
      _show(developmentCode == null ? message : '$message\n$developmentCode', Colors.teal);
    } catch (error) {
      if (mounted) _show('$error', Colors.deepOrange);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (_code.text.trim().length != 6) {
      _show('أدخلي رمز التحقق المكوّن من 6 أرقام', Colors.orange);
      return;
    }
    if (_password.text.length < 8) {
      _show('اختاري كلمة مرور من 8 أحرف أو أكثر', Colors.orange);
      return;
    }
    if (_password.text != _confirm.text) {
      _show('كلمتا المرور غير متطابقتين', Colors.orange);
      return;
    }
    setState(() => _busy = true);
    try {
      await PatientApi.instance.resetPassword(
        email: _email.text,
        code: _code.text,
        newPassword: _password.text,
      );
      if (!mounted) return;
      _show('تم تغيير كلمة المرور. سجلي الدخول بها الآن.', Colors.teal);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _show('$error', Colors.deepOrange);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('استعادة كلمة المرور')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const Text(
                'أدخلي البريد المرتبط بحسابك. إذا كان مؤكدًا، سنرسل رمزًا لتعيين كلمة مرور جديدة.',
                style: TextStyle(fontSize: 16, height: 1.6),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'البريد الإلكتروني', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : _requestCode,
                icon: const Icon(Icons.email_outlined),
                label: Text(_busy ? 'جارٍ الإرسال…' : _requested ? 'إعادة إرسال الرمز' : 'إرسال رمز الاستعادة'),
              ),
              if (_requested) ...[
                const SizedBox(height: 24),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'رمز التحقق', border: OutlineInputBorder(), counterText: ''),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة (8 أحرف على الأقل)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirm,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور الجديدة', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 18),
                FilledButton(onPressed: _busy ? null : _reset, child: Text(_busy ? 'جارٍ التحديث…' : 'حفظ كلمة المرور الجديدة')),
              ],
            ],
          ),
        ),
      );
}
