import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as google_web;

Widget buildGoogleSignInWebButton() {
  return LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.hasBoundedWidth && constraints.maxWidth > 0
          ? constraints.maxWidth
          : null;

      return google_web.renderButton(
        configuration: google_web.GSIButtonConfiguration(
          type: google_web.GSIButtonType.standard,
          theme: google_web.GSIButtonTheme.outline,
          size: google_web.GSIButtonSize.large,
          text: google_web.GSIButtonText.signinWith,
          shape: google_web.GSIButtonShape.pill,
          locale: 'id',
          minimumWidth: width,
        ),
      );
    },
  );
}
