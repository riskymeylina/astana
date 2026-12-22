import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/admin_report_service.dart';

void main() {
  final service = AdminReportService();

  test(
    'global report keeps sold properties separate from verified sold units',
    () {
      final report = service.parseGlobalReport(
        jsonEncode({
          'report': {
            'total_properties': 10,
            'available_properties': 3,
            'booking_properties': 2,
            'sold_properties': 5,
            'total_buyers': 11,
            'total_staff': 2,
            'total_transactions': 16,
            'confirmed_transactions': 0,
            'completed_historical_transactions': 0,
            'sold_units': 0,
            'unique_transacting_buyers': 10,
            'total_revenue': 0,
          },
        }),
      );

      expect(report.soldProperties, 5);
      expect(report.soldUnits, 0);
      expect(report.totalTransactions, 16);
    },
  );

  test('sales report parses canonical transaction and buyer totals', () {
    final report = service.parseSalesReport(
      jsonEncode({
        'summary': {
          'totalTransactions': 16,
          'uniqueTransactingBuyers': 10,
          'soldUnits': 0,
          'totalRevenue': 0,
          'paymentReviewTransactions': 2,
          'paymentReviewRevenue': 0,
        },
        'transactions': [],
        'historicalSales': [],
      }),
    );

    expect(report.totalTransactions, 16);
    expect(report.uniqueTransactingBuyers, 10);
    expect(report.soldUnits, 0);
    expect(report.paymentReviewTransactions, 2);
  });
}
