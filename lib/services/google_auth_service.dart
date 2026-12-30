import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class GoogleAuthCancelledException implements Exception {
  const GoogleAuthCancelledException();
}

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  static const Set<String> _cancelCodes = {
    'popup-closed-by-user',
    'cancelled-popup-request',
    'user-cancelled',
    'web-context-canceled',
    'canceled',
  };

  GoogleAuthProvider _buildGoogleProvider() {
    final provider = GoogleAuthProvider();
    provider.addScope('email');
    provider.addScope('profile');
    provider.setCustomParameters({'prompt': 'select_account'});
    return provider;
  }

  /// Signs in with Google via Firebase Auth and returns the Firebase ID token.
  Future<String> authenticate() async {
    final provider = _buildGoogleProvider();

    try {
      final UserCredential credential;
      if (kIsWeb) {
        credential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        credential = await FirebaseAuth.instance.signInWithProvider(provider);
      } else {
        throw UnsupportedError(
          'Login Google via Firebase belum mendukung platform ini.',
        );
      }

      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase tidak mengembalikan data akun Google.');
      }

      final idToken = await user.getIdToken(true);
      if (idToken == null || idToken.trim().isEmpty) {
        throw StateError('Firebase tidak mengembalikan ID token.');
      }

      return idToken;
    } on FirebaseAuthException catch (e) {
      final code = e.code.toLowerCase().trim();
      if (_cancelCodes.contains(code)) {
        throw const GoogleAuthCancelledException();
      }
      throw StateError(_mapFirebaseErrorMessage(code));
    }
  }

  /// Signs out from Firebase Auth without failing if Firebase isn't initialized.
  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      // Abaikan jika Firebase belum diinisialisasi (mis. pada widget test)
      // atau sesi Firebase sudah tidak aktif.
    }
  }

  String _mapFirebaseErrorMessage(String code) {
    switch (code) {
      case 'popup-blocked':
        return 'Popup login Google diblokir browser. Izinkan popup lalu coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode login lain.';
      case 'unauthorized-domain':
        return 'Domain aplikasi ini belum diizinkan di Firebase Authentication.';
      case 'operation-not-allowed':
        return 'Login Google belum diaktifkan di Firebase Console.';
      case 'user-disabled':
        return 'Akun Google ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi beberapa saat lagi.';
      default:
        return 'Login Google gagal ($code). Silakan coba lagi.';
    }
  }
}
