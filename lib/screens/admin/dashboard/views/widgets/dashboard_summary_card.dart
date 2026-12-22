import 'package:material_ui/material_ui.dart';

import '../../../../../widgets/summary_metric_card.dart';

class DashboardSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String? badge;
  final Color? badgeColor;
  final String? subtitle;
  final String? trend;
  final bool trendPositive;
  final List<Color>? gradientColors;

  const DashboardSummaryCard({
    super.key,
    required this.title,
    required this.value,
    this.badge,
    this.badgeColor,
    this.subtitle,
    this.trend,
    this.trendPositive = true,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    return SummaryMetricCard(
      title: title,
      value: value,
      subtitle: subtitle ?? '',
      badge: badge,
      accentColor: badgeColor ?? const Color(0xFF6F3212),
    );
  }
}
