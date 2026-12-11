import 'package:flutter/material.dart';

/// Masuk dengan Google belum terhubung ke Firebase Authentication,
/// jadi tombolnya hanya memberi tahu pengguna untuk memakai email.
void showGoogleSignInUnavailable(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Masuk dengan Google belum tersedia. Silakan gunakan email dan password.'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
