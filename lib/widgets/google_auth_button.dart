import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../services/google_auth_service.dart';
import 'google_sign_in_web_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_web_button.dart'
    as web_button;

class GoogleAuthButton extends StatefulWidget {
  const GoogleAuthButton({
    super.key,
    required this.isLoading,
    required this.onIdToken,
    required this.onError,
  });

  final bool isLoading;
  final Future<void> Function(String idToken) onIdToken;
  final void Function(Object error) onError;

  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authenticationEvents;
  Future<void>? _initialization;
  bool _isAuthenticating = false;

  double get _buttonHeight => kIsWeb ? 40 : 48;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _authenticationEvents = GoogleAuthService.instance.authenticationEvents
          .listen(_handleWebAuthenticationEvent, onError: _handleWebError);
      _initialization = GoogleAuthService.instance.initialize();
    }
  }

  @override
  void dispose() {
    _authenticationEvents?.cancel();
    super.dispose();
  }

  Future<void> _handleWebAuthenticationEvent(
    GoogleSignInAuthenticationEvent event,
  ) async {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;

    final idToken = event.user.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      widget.onError(StateError('Google tidak mengembalikan ID token.'));
      return;
    }

    await widget.onIdToken(idToken);
  }

  void _handleWebError(Object error) {
    if (_isCancellation(error)) return;
    widget.onError(error);
  }

  bool _isCancellation(Object error) =>
      error is GoogleSignInException &&
      error.code == GoogleSignInExceptionCode.canceled;

  Future<void> _authenticate() async {
    if (_isAuthenticating || widget.isLoading) return;
    setState(() => _isAuthenticating = true);

    try {
      final idToken = await GoogleAuthService.instance.authenticate();
      await widget.onIdToken(idToken);
    } catch (error) {
      if (!_isCancellation(error)) widget.onError(error);
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  Widget _buildNativeButton() {
    return OutlinedButton.icon(
      onPressed: widget.isLoading || _isAuthenticating ? null : _authenticate,
      icon: _buildGoogleLogo(),
      label: const Text('Google'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF1A1A1A),
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300, width: 1.2),
        fixedSize: Size.fromHeight(_buttonHeight),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildWebButton() {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildConfigurationErrorButton(snapshot.error!);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return IgnorePointer(
          ignoring: widget.isLoading,
          child: Opacity(
            opacity: widget.isLoading ? 0.6 : 1,
            child: web_button.buildGoogleSignInWebButton(),
          ),
        );
      },
    );
  }

  Widget _buildConfigurationErrorButton(Object error) {
    return OutlinedButton.icon(
      onPressed: widget.isLoading ? null : () => widget.onError(error),
      icon: _buildGoogleLogo(),
      label: const Text('Google'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF1A1A1A),
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300, width: 1.2),
        fixedSize: Size.fromHeight(_buttonHeight),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildGoogleLogo() =>
      Image.asset('assets/images/google.png', width: 20, height: 20);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: _buttonHeight,
        child: kIsWeb ? _buildWebButton() : _buildNativeButton(),
      ),
    );
  }
}
