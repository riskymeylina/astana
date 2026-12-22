import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/screens/auth/widgets/login_social_button.dart';
import 'package:mobile/widgets/google_auth_button.dart';

void main() {
  testWidgets('Google and Facebook buttons have matching dimensions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: Row(
                children: [
                  GoogleAuthButton(
                    isLoading: false,
                    onIdToken: _ignoreIdToken,
                    onError: _ignoreError,
                  ),
                  SizedBox(width: 12),
                  LoginSocialButton(
                    assetPath: 'assets/images/facebook.png',
                    label: 'Facebook',
                    onTap: _ignoreTap,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final buttons = find.byType(OutlinedButton);
    expect(buttons, findsNWidgets(2));

    final googleSize = tester.getSize(buttons.at(0));
    final facebookSize = tester.getSize(buttons.at(1));
    expect(googleSize, facebookSize);
    expect(googleSize.height, 48);
  });
}

Future<void> _ignoreIdToken(String idToken) async {}

void _ignoreError(Object error) {}

void _ignoreTap() {}
