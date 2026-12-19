import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../api.dart';
import '../ui.dart';

/// Username and password, then the authenticator code. The first time, the QR to add to the app.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSignedIn});
  final VoidCallback onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController(), _password = TextEditingController(), _code = TextEditingController();
  bool _busy = false, _needsCode = false;
  String? _otpauth, _secret;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final r = await Api.post('/api/admin/auth/login', {
        'username': _user.text,
        'password': _password.text,
        if (_needsCode) 'code': _code.text,
      });
      if (r['status'] == 'SIGNED_IN') {
        await Api.signedIn(r['token'], r['username']);
        widget.onSignedIn();
        return;
      }
      setState(() {
        _needsCode = true;
        _otpauth = r['otpauthUrl'];
        _secret = r['secret'];
      });
    } on ApiError catch (e) {
      if (e.code == 'TOTP_REQUIRED') {
        setState(() => _needsCode = true);
      } else if (mounted) {
        _code.clear();
        await showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: navy,
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 380,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'مزايا',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, color: navy, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    tr('لوحة التحكم', 'Admin dashboard'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: gold),
                  ),
                  const SizedBox(height: 22),
                  field(_user, tr('اسم المستخدم', 'Username'), ltr: true),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(labelText: tr('كلمة المرور', 'Password')),
                  ),
                  if (_otpauth != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        'امسح الرمز بتطبيق المصادقة (مثل Google Authenticator) ثم أدخل الرقم الظاهر فيه.',
                        'Scan this with an authenticator app, then enter the number it shows.',
                      ),
                    ),
                    Center(child: QrImageView(data: _otpauth!, size: 190)),
                    SelectableText(_secret!, textAlign: TextAlign.center, textDirection: TextDirection.ltr),
                  ],
                  if (_needsCode) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _code,
                      autofocus: true,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(labelText: tr('رمز التحقق', 'Authenticator code')),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(tr('دخول', 'Sign in'))),
                  TextButton(
                    onPressed: () => language.value = isArabic ? 'en' : 'ar',
                    child: Text(isArabic ? 'English' : 'العربية'),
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
