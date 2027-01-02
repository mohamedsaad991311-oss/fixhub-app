import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/invitations_service.dart';

class AcceptInvitationPage extends ConsumerStatefulWidget {
  const AcceptInvitationPage({
    super.key,
    required this.token,
  });

  final String token;

  @override
  ConsumerState<AcceptInvitationPage> createState() =>
      _AcceptInvitationPageState();
}

class _AcceptInvitationPageState extends ConsumerState<AcceptInvitationPage> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  InvitationDetails? _details;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInvitation();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _phoneToAuthEmail(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    return '$digits@fixhub.app';
  }

  Future<void> _loadInvitation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final service = ref.read(invitationsServiceProvider);
      final details = await service.getByToken(widget.token);
      if (!mounted) return;
      setState(() {
        _details = details;
        _error =
            details == null ? 'رابط الدعوة غير صالح أو منتهي الصلاحية.' : null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل تفاصيل الدعوة حالياً.';
        _loading = false;
      });
    }
  }

  Future<void> _loginAndAccept() async {
    final auth = Supabase.instance.client.auth;

    // لو المستخدم غير مسجل دخول، نطلب الرقم وكلمة المرور
    if (auth.currentUser == null) {
      final phone = _phoneController.text.trim();
      final password = _passwordController.text.trim();

      if (phone.isEmpty || password.length < 6) {
        setState(() {
          _error = 'أدخل رقم التليفون وكلمة مرور لا تقل عن 6 أحرف أو أرقام.';
        });
        return;
      }

      setState(() {
        _submitting = true;
        _error = null;
      });

      final email = _phoneToAuthEmail(phone);

      try {
        try {
          await auth.signInWithPassword(email: email, password: password);
        } on AuthException {
          await auth.signUp(email: email, password: password);
        }
      } on AuthException catch (e) {
        if (!mounted) return;
        setState(() {
          _error = e.message;
          _submitting = false;
        });
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _error = 'تعذر تسجيل الدخول أو تفعيل الحساب.';
          _submitting = false;
        });
        return;
      }
    } else {
      setState(() {
        _submitting = true;
        _error = null;
      });
    }

    // قبول الدعوة والانضمام للورشة المحددة في التوكن
    try {
      final service = ref.read(invitationsServiceProvider);
      final result = await service.accept(widget.token);
      if (!mounted) return;

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تم قبول الدعوة والانضمام للورشة بنجاح!')),
        );
        context.go('/');
      } else {
        setState(() {
          _error = result.errorMessageAr;
          _submitting = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'حدث خطأ أثناء قبول الدعوة.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = Supabase.instance.client.auth.currentUser != null;

    return Scaffold(
      appBar: AppBar(title: const Text('قبول دعوة الانضمام')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: _loading
                ? const CircularProgressIndicator()
                : _details == null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 56, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            _error ?? 'رابط الدعوة غير متاح.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadInvitation,
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.mail_outline, size: 56),
                          const SizedBox(height: 16),
                          const Text(
                            'تمت دعوتك للانضمام إلى الورشة',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (!isLoggedIn) ...[
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'رقم التليفون',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'كلمة المرور',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.lock),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_error != null) ...[
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red),
                            ),
                            const SizedBox(height: 12),
                          ],
                          ElevatedButton(
                            onPressed: _submitting ? null : _loginAndAccept,
                            child: _submitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isLoggedIn
                                        ? 'قبول الدعوة والانضمام'
                                        : 'دخول وانضمام للورشة',
                                  ),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}
