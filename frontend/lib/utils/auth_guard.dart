import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/auth_dialog.dart';

/// Jalankan [action] hanya jika user sudah login.
/// Jika belum, tampilkan popup login terlebih dahulu.
/// Setelah login berhasil, [action] TIDAK otomatis dijalankan —
/// user perlu tap lagi. Ini perilaku yang aman dan konsisten.
void requireAuth(BuildContext context, VoidCallback action) {
  if (AuthService.isLoggedIn) {
    action();
  } else {
    AuthDialog.showLogin(context);
  }
}

/// Versi async — menunggu dialog login selesai lalu cek ulang status.
/// Berguna kalau ingin langsung lanjut setelah user login di popup yang sama.
Future<void> requireAuthAsync(BuildContext context, VoidCallback action) async {
  if (AuthService.isLoggedIn) {
    action();
    return;
  }
  await AuthDialog.showLogin(context);
  if (AuthService.isLoggedIn) {
    action();
  }
}






