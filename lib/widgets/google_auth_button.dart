import 'package:material_ui/material_ui.dart';

import '../services/google_auth_service.dart';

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
  bool _isAuthenticating = false;

  static const double _buttonHeight = 48;

  Future<void> _authenticate() async {
    if (_isAuthenticating || widget.isLoading) return;
    setState(() => _isAuthenticating = true);

    try {
      final idToken = await GoogleAuthService.instance.authenticate();
      await widget.onIdToken(idToken);
    } on GoogleAuthCancelledException {
      // Pengguna menutup dialog login Google; tidak perlu menampilkan error.
    } catch (error) {
      widget.onError(error);
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  Widget _buildIcon() {
    if (_isAuthenticating) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return Image.asset('assets/images/google.png', width: 20, height: 20);
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: _buttonHeight,
        child: OutlinedButton.icon(
          onPressed: widget.isLoading || _isAuthenticating
              ? null
              : _authenticate,
          icon: _buildIcon(),
          label: const Text('Google'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF1A1A1A),
            backgroundColor: Colors.white,
            side: BorderSide(color: Colors.grey.shade300, width: 1.2),
            fixedSize: const Size.fromHeight(_buttonHeight),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
