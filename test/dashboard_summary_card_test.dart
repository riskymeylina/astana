import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/screens/admin/dashboard/views/widgets/dashboard_summary_card.dart';

void main() {
  testWidgets('dashboard summary card reacts to pointer hover', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: DashboardSummaryCard(title: 'Properti', value: '5'),
            ),
          ),
        ),
      ),
    );

    final scaleFinder = find.byType(AnimatedScale);
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await tester.pump();
    await mouse.moveTo(tester.getCenter(find.byType(DashboardSummaryCard)));
    await tester.pump();

    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1.015);

    await mouse.removePointer();
  });
}
