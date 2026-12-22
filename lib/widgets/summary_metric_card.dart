import 'package:material_ui/material_ui.dart';

class SummaryMetricCard extends StatefulWidget {
  final String title;
  final String value;
  final String subtitle;
  final String? badge;
  final Color accentColor;

  const SummaryMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    this.badge,
    this.accentColor = const Color(0xFF6F3212),
  });

  @override
  State<SummaryMetricCard> createState() => _SummaryMetricCardState();
}

class _SummaryMetricCardState extends State<SummaryMetricCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    const backingColor = Color(0xFF6F3212);
    final valueFontSize = widget.value.length > 14
        ? 20.0
        : widget.value.length > 9
        ? 26.0
        : 32.0;

    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.015 : 1,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          child: Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 370),
              child: SizedBox(
                height: 112,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      top: 6,
                      right: 6,
                      bottom: 0,
                      child: AnimatedContainer(
                        key: const ValueKey('summary-card-backplate'),
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: _isHovered
                              ? const Color(0xFF8B4F2A)
                              : backingColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 6,
                      top: 0,
                      right: 0,
                      bottom: 6,
                      child: AnimatedContainer(
                        key: const ValueKey('summary-card-surface'),
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _isHovered
                                ? const [Color(0xFFFFFCF8), Color(0xFFFFF8EF)]
                                : const [Color(0xFFFFF9F1), Color(0xFFF8EBDD)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE9D8C6)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF633A18,
                              ).withValues(alpha: _isHovered ? 0.09 : 0.035),
                              blurRadius: _isHovered ? 16 : 10,
                              offset: Offset(0, _isHovered ? 5 : 3),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 10, 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            widget.title,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF76543B),
                                              letterSpacing: 0.1,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (widget.badge != null &&
                                            widget.badge!.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: 0.08,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              widget.badge!,
                                              style: TextStyle(
                                                color: accent,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      widget.value,
                                      style: TextStyle(
                                        fontSize: valueFontSize,
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFF3E1E09),
                                        letterSpacing: -0.5,
                                        height: 1.1,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.subtitle,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF9A8070),
                                        height: 1.25,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SummaryMetricCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final int maxColumns;

  const SummaryMetricCardGrid({
    super.key,
    required this.cards,
    this.maxColumns = 5,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final responsiveColumns = constraints.maxWidth >= 1250
            ? 5
            : constraints.maxWidth >= 760
            ? 3
            : constraints.maxWidth >= 460
            ? 2
            : 1;
        final widthLimitedColumns = responsiveColumns < maxColumns
            ? responsiveColumns
            : maxColumns;
        final columns = cards.isNotEmpty && cards.length < widthLimitedColumns
            ? cards.length
            : widthLimitedColumns;
        const spacing = 12.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }
}
