import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/screens/admin/dashboard/views/widgets/dashboard_summary_card.dart';
import 'package:mobile/widgets/summary_metric_card.dart';

void main() {
  testWidgets('summary metric cards have the same size and are not tappable', (
    tester,
  ) async {
    const firstCardKey = ValueKey('first-summary-card');
    const secondCardKey = ValueKey('second-summary-card');
    const dashboardCardKey = ValueKey('dashboard-summary-card');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            child: SummaryMetricCardGrid(
              cards: [
                SummaryMetricCard(
                  key: firstCardKey,
                  title: 'Total Transaksi',
                  value: '12',
                  subtitle: 'Pesanan properti',
                ),
                SummaryMetricCard(
                  key: secondCardKey,
                  title: 'Total Pendapatan',
                  value: 'Rp 990.000.000',
                  subtitle: 'Pembayaran terverifikasi',
                ),
                DashboardSummaryCard(
                  key: dashboardCardKey,
                  title: 'Total Properti',
                  value: '12',
                  badge: 'Portofolio',
                  subtitle: 'Semua unit terdaftar',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final first = find.byKey(firstCardKey);
    final second = find.byKey(secondCardKey);
    final dashboard = find.byKey(dashboardCardKey);
    expect(tester.getSize(first).height, 112);
    expect(tester.getSize(second).height, 112);
    expect(tester.getSize(dashboard).height, 112);
    final backplate = find.descendant(
      of: first,
      matching: find.byKey(const ValueKey('summary-card-backplate')),
    );
    final surface = find.descendant(
      of: first,
      matching: find.byKey(const ValueKey('summary-card-surface')),
    );
    final backplateRect = tester.getRect(backplate);
    final surfaceRect = tester.getRect(surface);
    expect(backplateRect.left, lessThan(surfaceRect.left));
    expect(backplateRect.top, greaterThan(surfaceRect.top));
    expect(backplateRect.bottom, greaterThan(surfaceRect.bottom));
    expect(surfaceRect.left - backplateRect.left, 6);
    expect(backplateRect.bottom - surfaceRect.bottom, 6);
    expect(
      tester
          .widget<Text>(
            find.descendant(of: first, matching: find.text('Total Transaksi')),
          )
          .style
          ?.fontSize,
      14,
    );
    expect(
      tester
          .widget<Text>(find.descendant(of: first, matching: find.text('12')))
          .style
          ?.fontSize,
      32,
    );
    expect(
      tester
          .widgetList<GestureDetector>(
            find.descendant(of: first, matching: find.byType(GestureDetector)),
          )
          .where((gesture) => gesture.onTap != null),
      isEmpty,
    );
    expect(
      find.descendant(of: first, matching: find.byType(InkWell)),
      findsNothing,
    );
    expect(
      find.descendant(of: first, matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets('summary metric cards stay compact on wide layouts', (
    tester,
  ) async {
    const cardKey = ValueKey('wide-summary-card');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 500,
              child: SummaryMetricCard(
                key: cardKey,
                title: 'Total Properti',
                value: '10',
                subtitle: 'Unit terdaftar',
              ),
            ),
          ),
        ),
      ),
    );

    final card = find.byKey(cardKey);
    final surface = find.descendant(
      of: card,
      matching: find.byKey(const ValueKey('summary-card-surface')),
    );
    expect(tester.getSize(surface).width, 364);
    expect(tester.getSize(surface).height, 106);
  });

  testWidgets('wide metric grids use only the columns they need', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const firstKey = ValueKey('wide-grid-card-1');
    const secondKey = ValueKey('wide-grid-card-2');
    const thirdKey = ValueKey('wide-grid-card-3');
    const fourthKey = ValueKey('wide-grid-card-4');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SummaryMetricCardGrid(
            cards: [
              SummaryMetricCard(
                key: firstKey,
                title: 'Total Penjualan',
                value: '10',
                subtitle: 'Transaksi sukses',
              ),
              SummaryMetricCard(
                key: secondKey,
                title: 'Unit Terjual',
                value: '8',
                subtitle: 'Transaksi selesai',
              ),
              SummaryMetricCard(
                key: thirdKey,
                title: 'Pembeli',
                value: '6',
                subtitle: 'Pembeli unik',
              ),
              SummaryMetricCard(
                key: fourthKey,
                title: 'Pendapatan',
                value: 'Rp 990.000.000',
                subtitle: 'Terverifikasi',
              ),
            ],
          ),
        ),
      ),
    );

    final firstRect = tester.getRect(find.byKey(firstKey));
    final lastRect = tester.getRect(find.byKey(fourthKey));
    expect(tester.getSize(find.byKey(firstKey)).width, greaterThan(350));
    expect(lastRect.top, firstRect.top);
    expect(lastRect.right, closeTo(1600, 1));
  });

  testWidgets('summary metric card responds to hover without click cursor', (
    tester,
  ) async {
    const cardKey = ValueKey('hover-summary-card');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: SummaryMetricCard(
                key: cardKey,
                title: 'Pembeli',
                value: '4',
                subtitle: 'Pembeli unik',
              ),
            ),
          ),
        ),
      ),
    );

    final card = find.byKey(cardKey);
    final scaleFinder = find.descendant(
      of: card,
      matching: find.byType(AnimatedScale),
    );
    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1);
    final mouseRegion = find.descendant(
      of: card,
      matching: find.byType(MouseRegion),
    );
    expect(
      tester.widget<MouseRegion>(mouseRegion).cursor,
      SystemMouseCursors.basic,
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await tester.pump();
    await mouse.moveTo(tester.getCenter(card));
    await tester.pump();

    expect(tester.widget<AnimatedScale>(scaleFinder).scale, 1.015);
    await mouse.removePointer();
  });
}
