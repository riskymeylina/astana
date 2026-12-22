import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_config.dart';

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  Future<void>? _initialization;

  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents =>
      GoogleSignIn.instance.authenticationEvents;

  Future<void> initialize() {
    _initialization ??= _initialize();
    return _initialization!;
  }

  Future<void> _initialize() async {
    final webClientId = AppConfig.googleWebClientId.trim();
    final iosClientId = AppConfig.googleIosClientId.trim();

    if (webClientId.isEmpty) {
      throw StateError('Google Web OAuth Client ID belum dikonfigurasi.');
    }

    if (kIsWeb) {
      await GoogleSignIn.instance.initialize(clientId: webClientId);
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      await GoogleSignIn.instance.initialize(serverClientId: webClientId);
      return;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (iosClientId.isEmpty) {
        throw StateError('Google iOS OAuth Client ID belum dikonfigurasi.');
      }
      await GoogleSignIn.instance.initialize(
        clientId: iosClientId,
        serverClientId: webClientId,
      );
      return;
    }

    throw UnsupportedError('Google Sign-In belum mendukung platform ini.');
  }

  Future<String> authenticate() async {
    await initialize();
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw UnsupportedError(
        'Gunakan tombol Google yang disediakan untuk platform ini.',
      );
    }

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google tidak mengembalikan ID token.');
    }
    return idToken;
  }
}
