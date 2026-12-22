import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../../../services/admin_report_service.dart';
import '../../../../../models/recap_transaction_model.dart';

class DashboardChartSection extends StatefulWidget {
  const DashboardChartSection({super.key});

  @override
  State<DashboardChartSection> createState() => _DashboardChartSectionState();
}

class _DashboardChartSectionState extends State<DashboardChartSection> {
  final AdminReportService _reportService = AdminReportService();
  bool _isLoading = true;
  String _selectedPeriod = '6 Bulan';
  List<RecapTransaction> _transactions = [];

  final List<String> _periods = [
    '1 Bulan',
    '3 Bulan',
    '6 Bulan',
    '1 Tahun',
    'Semua Waktu',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    DateTime? from;
    final now = DateTime.now();

    if (_selectedPeriod == '1 Bulan') {
      from = DateTime(now.year, now.month - 1, now.day);
    } else if (_selectedPeriod == '3 Bulan') {
      from = DateTime(now.year, now.month - 3, now.day);
    } else if (_selectedPeriod == '6 Bulan') {
      from = DateTime(now.year, now.month - 6, now.day);
    } else if (_selectedPeriod == '1 Tahun') {
      from = DateTime(now.year - 1, now.month, now.day);
    }

    try {
      final response = await _reportService.getTransactions(
        from: from,
        to: now,
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final result = _reportService.parseSalesReport(response.body);
        setState(() {
          _transactions = RecapTransaction.combine(
            orders: result.transactions,
            historicalSales: result.historicalSales,
          ).where((t) => t.isConfirmed).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Map<String, double> _getMonthlyData() {
    final Map<String, double> data = {};
    for (var t in _transactions) {
      if (t.date != null) {
        final dt = t.date!.toLocal();
        final monthStr = DateFormat('MMM yy', 'id_ID').format(dt);
        data[monthStr] = (data[monthStr] ?? 0) + t.amount;
      }
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    final data = _getMonthlyData();
    final now = DateTime.now();
    final periodCount = switch (_selectedPeriod) {
      '1 Bulan' => 1,
      '3 Bulan' => 3,
      '6 Bulan' => 6,
      '1 Tahun' => 12,
      _ => data.keys.isEmpty ? 6 : data.length.clamp(6, 12),
    };
    final labels = List.generate(periodCount, (index) {
      final month = DateTime(
        now.year,
        now.month - (periodCount - 1 - index),
        1,
      );
      return DateFormat('MMM yy', 'id_ID').format(month);
    });
    final values = labels.map((label) => data[label] ?? 0).toList();
    final hasSales = values.any((value) => value > 0);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grafik Penjualan',
                style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPeriod,
                    isDense: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _selectedPeriod = newValue;
                        });
                        _loadData();
                      }
                    },
                    items: _periods.map<DropdownMenuItem<String>>((
                      String value,
                    ) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      CustomPaint(
                        size: const Size(double.infinity, double.infinity),
                        painter: _RealLineChartPainter(values: values),
                      ),
                      if (!hasSales)
                        const Center(
                          child: Text(
                            'Belum ada penjualan pada periode ini',
                            style: TextStyle(
                              color: Color(0xFF9A8070),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          if (labels.isNotEmpty)
            Row(
              children: labels.map((label) {
                return Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF9A8070),
                      fontSize: 10,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _RealLineChartPainter extends CustomPainter {
  final List<double> values;

  _RealLineChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final plotRect = Rect.fromLTWH(0, 8, size.width, size.height - 16);
    final gridPaint = Paint()
      ..color = const Color(0xFFEDE5DD)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = plotRect.top + (plotRect.height * i / 4);
      canvas.drawLine(
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        gridPaint,
      );
    }

    final paint = Paint()
      ..color = const Color(0xFF8B4F2A)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF8B4F2A).withValues(alpha: 0.22),
          const Color(0xFF8B4F2A).withValues(alpha: 0.01),
        ],
      ).createShader(plotRect)
      ..style = PaintingStyle.fill;

    double maxVal = values.reduce((curr, next) => curr > next ? curr : next);
    if (maxVal == 0) maxVal = 1; // Prevent division by zero

    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? plotRect.center.dx
          : plotRect.left + (i / (values.length - 1)) * plotRect.width;
      final y =
          plotRect.bottom - ((values[i] / maxVal) * plotRect.height * 0.82);
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final controlX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        controlX,
        previous.dy,
        controlX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, plotRect.bottom)
      ..lineTo(points.first.dx, plotRect.bottom)
      ..close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    final dotPaint = Paint()
      ..color = const Color(0xFF8B4F2A)
      ..style = PaintingStyle.fill;

    for (var point in points) {
      if (values[points.indexOf(point)] > 0) {
        canvas.drawCircle(point, 5, dotPaint);
        canvas.drawCircle(point, 2.5, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
