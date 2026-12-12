import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:odotrack/modules/main_screen.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'google_web_button.dart';

const String _googleWebClientId =
    '460025605068-7403r0ou85bra9un4i7dpdi4367eue2j.apps.googleusercontent.com';

bool _googleInitialized = false;

Future<void> signOutGoogleIfInitialized() async {
  if (!_googleInitialized) return;
  try {
    await GoogleSignIn.instance.signOut();
  } catch (_) {}
}

Future<void> _ensureGoogleInitialized() async {
  if (_googleInitialized) return;
  await GoogleSignIn.instance.initialize(
    clientId: kIsWeb ? _googleWebClientId : null,
    serverClientId: kIsWeb ? null : _googleWebClientId,
  );
  _googleInitialized = true;
}

/// Membuka alur Google Sign-In asli (Android native atau Google Identity Services di Web).
Future<void> showGoogleSignInUnavailable(BuildContext context) async {
  try {
    await _ensureGoogleInitialized();
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal menyiapkan Google Sign-In: $e'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  if (!context.mounted) return;

  if (GoogleSignIn.instance.supportsAuthenticate()) {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      if (!context.mounted) return;
      await _finishGoogleLogin(
        context,
        name: account.displayName ?? '',
        email: account.email,
      );
    } on GoogleSignInException catch (e) {
      if (!context.mounted) return;
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login Google dibatalkan / gagal: ${e.description ?? e.code.name}'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login Google gagal: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return;
  }

  // Di Chrome / Web: gunakan tombol resmi Google Identity Services (renderButton)
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _WebGoogleSignInSheet(parentContext: context),
  );
}

Future<bool> _finishGoogleLogin(
  BuildContext context, {
  required String name,
  required String email,
}) async {
  final error = await AppDataStore.instance.loginWithGoogle(
    name: name,
    email: email,
  );
  if (!context.mounted) return false;

  if (error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return false;
  }

  final displayName = AppDataStore.instance.userName;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const MainScreen()),
    (route) => false,
  );
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Berhasil masuk dengan Google sebagai $displayName!'),
      backgroundColor: AppColors.success,
      behavior: SnackBarBehavior.floating,
    ),
  );
  return true;
}

class _WebGoogleSignInSheet extends StatefulWidget {
  final BuildContext parentContext;
  const _WebGoogleSignInSheet({required this.parentContext});

  @override
  State<_WebGoogleSignInSheet> createState() => _WebGoogleSignInSheetState();
}

class _WebGoogleSignInSheetState extends State<_WebGoogleSignInSheet> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _sub;
  bool _isSigningIn = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _sub = GoogleSignIn.instance.authenticationEvents.listen(
      (event) async {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          if (_isSigningIn) return;
          setState(() {
            _isSigningIn = true;
            _errorText = null;
          });
          final parentCtx = widget.parentContext;
          if (mounted) Navigator.pop(context);
          if (!parentCtx.mounted) return;
          await _finishGoogleLogin(
            parentCtx,
            name: event.user.displayName ?? '',
            email: event.user.email,
          );
        }
      },
      onError: (Object err) {
        if (!mounted) return;
        setState(() {
          _isSigningIn = false;
          _errorText = 'Login Google gagal: $err';
        });
      },
    );

    GoogleSignIn.instance.attemptLightweightAuthentication();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Masuk dengan Google',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Klik tombol Google di bawah untuk memilih akun Google kamu.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          if (_isSigningIn)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: CircularProgressIndicator(),
            )
          else
            Center(child: buildGoogleWebSignInButton()),
          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}
