import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../../services/patient_api.dart';
import '../../widgets/app_logo.dart';
import 'patient_landing_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _patientCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registering = false;

  Future<void> _register() async {
    final patientCode = _patientCodeController.text
        .trim()
        .replaceFirst(RegExp(r'[\s.,،؛:]+$'), '')
        .toUpperCase();
    final email = _emailController.text.trim();
    final pass = _passwordController.text.trim();

    if (patientCode.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppState.instance.tr(
              'يرجى ملء جميع الحقول',
              'Please fill all fields',
            ),
            style: TextStyle(fontSize: 18),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppState.instance.tr('أدخل بريدًا إلكترونيًا بصيغة صحيحة', 'Enter a valid email address')),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.orange,
      ));
      return;
    }
    if (pass.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppState.instance.tr('كلمة المرور يجب أن تكون 8 أحرف على الأقل', 'Password must be at least 8 characters')),
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    setState(() => _registering = true);
    try {
      final registration = await PatientApi.instance.registerAccount(
        patientCode: patientCode,
        email: email,
        password: pass,
      );
      if (!mounted) return;
      if (registration['emailVerified'] != true) {
        final developmentCode = registration['developmentCode']?.toString();
        final code = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => _VerificationCodeDialog(
            email: email,
            developmentCode: developmentCode,
          ),
        );
        if (code == null || !mounted) return;
        await PatientApi.instance.verifyEmail(email: email, code: code);
      }
      final signedIn = await AppState.instance.loginUser(email, pass);
      if (!signedIn) throw Exception('تم إنشاء الحساب لكن تعذر تسجيل الدخول. حاولي تسجيل الدخول من جديد.');
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => patientLandingPage()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "${AppState.instance.tr('تعذر إكمال التسجيل.', 'Could not complete registration.')}\n$error",
            style: TextStyle(fontSize: 16),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _registering = false);
    }
  }

  @override
  void dispose() {
    _patientCodeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.tr('إنشاء حساب جديد', 'Create Account'),
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width >= 560
                  ? 500
                  : MediaQuery.sizeOf(context).width - 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppLogo(size: 68),
                  const SizedBox(height: 18),
                  Text(
                    state.tr('تسجيل مريض جديد', 'Patient Registration'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _patientCodeController,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      labelText: state.tr('رمز المريض من المعالج',
                          'Patient code from your therapist'),
                      helperText: state.tr('تجده في ملفك على بوابة المعالج',
                          'Find it in your profile on the therapist portal'),
                      labelStyle: TextStyle(fontSize: 15),
                      prefixIcon: const Icon(Icons.confirmation_number_outlined,
                          color: Color(0xFF159A9C), size: 23),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 15, horizontal: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      labelText: state.tr('البريد الإلكتروني', 'Email'),
                      labelStyle: TextStyle(fontSize: 15),
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                        color: Color(0xFF159A9C),
                        size: 23,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    style: TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      labelText: state.tr('كلمة المرور', 'Password'),
                      labelStyle: TextStyle(fontSize: 15),
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: Color(0xFF159A9C),
                        size: 23,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 23),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _registering ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF159A9C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                        _registering
                            ? state.tr('جارٍ ربط الحساب…', 'Linking account…')
                            : state.tr(
                                'إنشاء الحساب والبدء', 'Register & Start'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // التنبيه القانوني في صفحة التسجيل أيضاً
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      state.clinicalDisclaimer,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerificationCodeDialog extends StatefulWidget {
  const _VerificationCodeDialog({required this.email, this.developmentCode});
  final String email;
  final String? developmentCode;

  @override
  State<_VerificationCodeDialog> createState() => _VerificationCodeDialogState();
}

class _VerificationCodeDialogState extends State<_VerificationCodeDialog> {
  final _codeController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.developmentCode != null) {
      _codeController.text = widget.developmentCode!;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      final result = await PatientApi.instance.resendVerification(widget.email);
      final developmentCode = result['developmentCode']?.toString();
      if (developmentCode != null) {
        _codeController.text = developmentCode;
        setState(() {});
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تم طلب رمز جديد. تحققي من بريدك أو استخدمي الرمز المحلي الظاهر.'),
        duration: Duration(seconds: 2),
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('تأكيد البريد الإلكتروني'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.developmentCode == null
              ? 'أدخلِي الرمز المرسل إلى ${widget.email}.'
              : 'لا يوجد بريد تجريبي مضبوط. هذا رمز التطوير المحلي لحسابك:'),
          if (widget.developmentCode != null) ...[
            const SizedBox(height: 8),
            SelectableText(widget.developmentCode!, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 3)),
          ],
          const SizedBox(height: 12),
          TextField(controller: _codeController, keyboardType: TextInputType.number,
            maxLength: 6, textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'رمز التأكيد', counterText: ''),),
          TextButton(onPressed: _sending ? null : _resend, child: const Text('إعادة إرسال الرمز')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, _codeController.text.trim()), child: const Text('تأكيد')),
        ],
      );
}
