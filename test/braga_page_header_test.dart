import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/widgets/braga_page_header.dart';

void main() {
  testWidgets('back navigation is a chevron without a filled button box', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BragaPageHeader(title: 'Detail', subtitle: 'Informasi'),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    final backButton = tester.widget<IconButton>(find.byType(IconButton));
    expect(backButton.style?.backgroundColor, isNull);
  });

  testWidgets('header can hide back navigation on top-level pages', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BragaPageHeader(
            title: 'Dashboard',
            subtitle: 'Ringkasan',
            showBackButton: false,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_left_rounded), findsNothing);
  });

  testWidgets('back navigation opens home when there is no previous page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(
          body: BragaPageHeader(title: 'Profil Saya', subtitle: 'Akun'),
        ),
        routes: {'/home': (_) => const Scaffold(body: Text('Beranda'))},
      ),
    );

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
  });
}
