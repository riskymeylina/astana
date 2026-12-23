import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../models/buyer_record_model.dart';
import '../../../../models/recap_transaction_model.dart';
import '../../../../services/admin_report_service.dart';
import '../../../../services/admin_buyer_record_service.dart';
import '../../../../models/purchase_order_model.dart';
import '../../../../widgets/braga_page_header.dart';
import '../../../../widgets/summary_metric_card.dart';
import 'transaction_detail_page.dart';
import '../purchases/purchase_detail_page.dart';
import '../../utils/file_saver.dart'; // Perbaikan: menggunakan path internal folder yang sama

class SalesReportPage extends StatefulWidget {
  const SalesReportPage({super.key});

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  final AdminReportService _service = AdminReportService();
  final AdminBuyerRecordService _buyerRecordService = AdminBuyerRecordService();

  AdminSalesReportResult? _result;
  List<BuyerRecord> _buyerRecords = const [];
  List<String> _propertyOptions = const [];
  bool _loading = true;
  String? _error;

  // Filter state
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedStatus;
  String? _selectedPaymentMethod;
  String? _selectedProperty;

  // Pagination
  int _currentPage = 1;
  static const int _pageSize = 10;

  // Filtered/paged list
  List<PurchaseOrderModel> _filteredTransactions = [];
  List<HistoricalSale> _filteredHistoricalSales = [];
  List<PurchaseOrderModel> _summaryTransactions = [];
  List<HistoricalSale> _summaryHistoricalSales = [];
  String? _loadedStatus;
  DateTime? _loadedFromDate;
  DateTime? _loadedToDate;

  static const _brown = Color(0xFF7A3B1E);
  static const _border = Color(0xFFE7CCAE);
  static const _bg = Color(0xFFFFF8F0);

  final List<String> _statusOptions = [
    'confirmed',
    'pending_payment',
    'payment_uploaded',
    'payment_review',
    'rejected',
    'cancelled',
  ];

  final Map<String, String> _statusLabels = {
    'confirmed': 'Terjual',
    'pending_payment': 'Pending',
    'payment_uploaded': 'Dipesan',
    'payment_review': 'Menunggu Konfirmasi Staf',
    'rejected': 'Ditolak',
    'cancelled': 'Dibatalkan',
  };

  final Map<String, Color> _statusColors = {
    'confirmed': const Color(0xFF1B874B),
    'pending_payment': const Color(0xFF1967D2),
    'payment_uploaded': const Color(0xFFCB7D2A),
    'payment_review': const Color(0xFFCB7D2A),
    'rejected': const Color(0xFFC74C4C),
    'cancelled': const Color(0xFF6C6C6C),
  };

  @override
  void initState() {
    super.initState();
    _loadPropertyOptions();
    _loadReport();
  }

  Future<void> _loadPropertyOptions() async {
    try {
      final response = await _service.getAvailabilityReport();
      if (!mounted || response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
      final result = _service.parseAvailabilityReport(response.body);
      if (!mounted) return;
      setState(() {
        _propertyOptions =
            result.properties
                .map((property) => property.title.trim())
                .where((title) => title.isNotEmpty)
                .toSet()
                .toList()
              ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      });
    } catch (_) {}
  }

  Future<void> _loadReport() async {
    final requestStatus = _selectedStatus;
    final requestHistoricalStatus = switch (_selectedStatus) {
      'confirmed' => 'completed',
      'pending_payment' => 'pending',
      'cancelled' => 'cancelled',
      _ => null,
    };
    final requestFrom = _fromDate;
    final requestTo = _toDate;
    setState(() {
      _loading = true;
      _error = null;
    });
    final buyerRecordsFuture = _loadBuyerRecords();
    try {
      final res = await _service.getTransactions(
        status: requestStatus,
        historicalStatus: requestHistoricalStatus,
        from: requestFrom,
        to: requestTo,
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final result = _service.parseSalesReport(res.body);
        setState(() {
          _result = result;
          _loadedStatus = requestStatus;
          _loadedFromDate = requestFrom;
          _loadedToDate = requestTo;
          _loading = false;
        });
        _applyFilters();
      } else {
        setState(() {
          _error = _service.parseMessage(res.body);
          _loading = false;
        });
      }
      await buyerRecordsFuture;
    } catch (_) {
      await buyerRecordsFuture;
      if (!mounted) return;
      setState(() {
        _error = 'Tidak dapat terhubung ke server';
        _loading = false;
      });
    }
  }

  Future<void> _loadBuyerRecords() async {
    try {
      final records = <BuyerRecord>[];
      var page = 1;
      var total = 0;
      do {
        final response = await _buyerRecordService.getBuyerRecords(
          page: page,
          limit: 100,
        );
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw StateError(_buyerRecordService.parseMessage(response.body));
        }
        records.addAll(_buyerRecordService.parseBuyerRecords(response.body));
        total = _buyerRecordService.parseTotalCount(response.body);
        page++;
      } while (records.length < total);

      if (!mounted) return;
      setState(() {
        _buyerRecords = records;
      });
      if (_result != null) _applyFilters();
    } catch (error) {
      debugPrint('SalesReportPage: failed to load buyer records: $error');
    }
  }

  void _applyFilters() {
    if (_result == null) return;
    var list = List<PurchaseOrderModel>.from(_result!.transactions);
    var historicalSales = List<HistoricalSale>.from(_result!.historicalSales);

    if (_selectedStatus != null) {
      list = list.where((t) => t.status == _selectedStatus).toList();
    }
    if (_selectedPaymentMethod != null) {
      list = list
          .where(
            (t) =>
                t.paymentMethod.toLowerCase() ==
                _selectedPaymentMethod!.toLowerCase(),
          )
          .toList();
      historicalSales = historicalSales
          .where(
            (sale) =>
                (sale.paymentMethod ?? '').toLowerCase() ==
                _selectedPaymentMethod!.toLowerCase(),
          )
          .toList();
    }
    if (_fromDate != null) {
      list = list.where(_matchesTransactionDate).toList();
      historicalSales = historicalSales
          .where((sale) => _matchesDateRange(sale.transactionDate))
          .toList();
    }
    if (_toDate != null) {
      list = list.where(_matchesTransactionDate).toList();
      historicalSales = historicalSales
          .where((sale) => _matchesDateRange(sale.transactionDate))
          .toList();
    }
    if (_selectedProperty != null) {
      list = list
          .where(
            (transaction) => transaction.propertyTitle == _selectedProperty,
          )
          .toList();
      historicalSales = historicalSales
          .where(
            (sale) =>
                (sale.propertyTitleCurrent ?? sale.propertyNameSnapshot) ==
                _selectedProperty,
          )
          .toList();
    }

    final summaryTransactions = List<PurchaseOrderModel>.from(list);
    final summaryHistoricalSales = List<HistoricalSale>.from(historicalSales);
    final canonicalTransactions = RecapTransaction.combine(
      orders: list,
      historicalSales: historicalSales,
      buyerRecords: _buyerRecords,
    );
    list = canonicalTransactions
        .where((transaction) => transaction.order != null)
        .map((transaction) => transaction.order!)
        .toList();
    historicalSales = canonicalTransactions
        .where((transaction) => transaction.historicalSale != null)
        .map((transaction) => transaction.historicalSale!)
        .toList();

    setState(() {
      _summaryTransactions = summaryTransactions;
      _summaryHistoricalSales = summaryHistoricalSales;
      _filteredTransactions = list;
      _filteredHistoricalSales = historicalSales;
      _currentPage = 1;
    });
  }

  bool _matchesDateRange(DateTime? date) {
    if (date == null) return false;
    final day = DateTime(date.year, date.month, date.day);
    if (_fromDate != null &&
        day.isBefore(
          DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day),
        )) {
      return false;
    }
    if (_toDate != null &&
        day.isAfter(DateTime(_toDate!.year, _toDate!.month, _toDate!.day))) {
      return false;
    }
    return true;
  }

  bool _matchesTransactionDate(PurchaseOrderModel transaction) =>
      _matchesDateRange(
        DateTime.tryParse(
          transaction.processedAt ??
              transaction.updatedAt ??
              transaction.createdAt ??
              '',
        ),
      );

  List<RecapTransaction> get _pagedCanonicalTransactions {
    final all = _canonicalTransactions;
    final start = (_currentPage - 1) * _pageSize;
    final end = (start + _pageSize).clamp(0, all.length);
    if (start >= all.length) return [];
    return all.sublist(start, end);
  }

  int get _totalPages =>
      (_canonicalTransactions.length / _pageSize).ceil().clamp(1, 999);

  String _formatCurrency(double amount) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);

  String _formatDate(String? raw, {bool withTime = false}) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final datePart = DateFormat('dd MMM yyyy', 'id_ID').format(dt);
      if (withTime) {
        return '$datePart, ${DateFormat('HH:mm').format(dt)} WIB';
      }
      return datePart;
    } catch (_) {
      return raw;
    }
  }

  // Summary stats
  List<RecapTransaction> get _canonicalTransactions => RecapTransaction.combine(
    orders: _filteredTransactions,
    historicalSales: _filteredHistoricalSales,
    buyerRecords: _buyerRecords,
  );

  int get _totalTransactions => _canonicalTransactions.length;

  bool get _canUseBackendSummary =>
      _result?.hasBackendSummary == true &&
      _selectedPaymentMethod == null &&
      _selectedProperty == null &&
      _loadedStatus == _selectedStatus &&
      _sameDate(_loadedFromDate, _fromDate) &&
      _sameDate(_loadedToDate, _toDate);

  bool _sameDate(DateTime? left, DateTime? right) {
    if (left == null || right == null) return left == right;
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  RecapTransactionSummary get _localSummary => RecapTransactionSummary.fromData(
    orders: _summaryTransactions,
    historicalSales: _summaryHistoricalSales,
    buyerRecords: _buyerRecords,
  );

  double get _totalRevenue => _canUseBackendSummary
      ? _result!.totalRevenue
      : _localSummary.totalRevenue;

  int get _totalPropertiesSold =>
      _canUseBackendSummary ? _result!.soldUnits : _localSummary.soldUnits;

  int get _paymentReviewTransactions => _canUseBackendSummary
      ? _result!.paymentReviewTransactions
      : _localSummary.paymentReviewTransactions;

  double get _paymentReviewRevenue => _canUseBackendSummary
      ? _result!.paymentReviewRevenue
      : _localSummary.paymentReviewRevenue;

  int get _totalBuyers {
    return _canonicalTransactions
        .map((transaction) => transaction.buyerKey(_buyerRecords))
        .toSet()
        .length;
  }

  BuyerRecord? _buyerRecordForSale(HistoricalSale sale) {
    for (final buyer in _buyerRecords) {
      if (buyer.id == sale.buyerRecordId) return buyer;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          BragaPageHeader(
            title: 'Laporan Penjualan Properti',
            subtitle:
                'Pantau seluruh transaksi penjualan properti yang telah berhasil diproses.',
            decorativeIcon: Icons.bar_chart_rounded,
            showBackButton: !kIsWeb,
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _buildError()
                : _buildContent(),
          ),
          _buildBottomActionBar(),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final actions = [
              _FooterActionButton(
                icon: Icons.table_chart_rounded,
                label: 'Export Excel',
                color: const Color(0xFF1D6F42),
                onTap: _exportToExcel,
              ),
              _FooterActionButton(
                icon: Icons.picture_as_pdf_rounded,
                label: 'Export PDF',
                color: const Color(0xFFD93025),
                onTap: _exportToPdf,
              ),
              _FooterActionButton(
                icon: Icons.print_rounded,
                label: 'Cetak Laporan',
                color: _brown,
                onTap: _printReport,
              ),
            ];

            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < actions.length; index++) ...[
                    if (index > 0) const SizedBox(height: 10),
                    actions[index],
                  ],
                ],
              );
            }
            return Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 10,
                children: actions,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loadReport,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
            style: FilledButton.styleFrom(backgroundColor: _brown),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterBar(),
            const SizedBox(height: 20),
            _buildSummaryCards(),
            const SizedBox(height: 20),
            _buildTransactionTable(),
            const SizedBox(height: 16),
            _buildPagination(),
            const SizedBox(height: 28),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _FilterField(
                  label: 'Tanggal Awal',
                  value: _fromDate != null
                      ? DateFormat('dd/MM/yyyy').format(_fromDate!)
                      : null,
                  placeholder: '01/05/2026',
                  icon: Icons.calendar_today_rounded,
                  onTap: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _fromDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (p != null) {
                      setState(() => _fromDate = p);
                      _applyFilters();
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FilterField(
                  label: 'Tanggal Akhir',
                  value: _toDate != null
                      ? DateFormat('dd/MM/yyyy').format(_toDate!)
                      : null,
                  placeholder: '12/06/2026',
                  icon: Icons.calendar_today_rounded,
                  onTap: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: _toDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (p != null) {
                      setState(() => _toDate = p);
                      _applyFilters();
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DropdownFilter<String>(
                  label: 'Status Transaksi',
                  value: _selectedStatus,
                  placeholder: 'Semua Status',
                  items: _statusOptions,
                  itemLabel: (s) => _statusLabels[s] ?? s,
                  onChanged: (v) {
                    setState(() => _selectedStatus = v);
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DropdownFilter<String>(
                  label: 'Metode Pembayaran',
                  value: _selectedPaymentMethod,
                  placeholder: 'Semua Metode',
                  items: const ['QRIS'],
                  itemLabel: (s) => s,
                  onChanged: (v) {
                    setState(() => _selectedPaymentMethod = v);
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DropdownFilter<String>(
                  label: 'Properti',
                  value: _selectedProperty,
                  placeholder: 'Semua Properti',
                  items: _propertyOptions.isNotEmpty
                      ? _propertyOptions
                      : {
                          ...?_result?.transactions
                              .map((t) => t.propertyTitle)
                              .where((title) => title.isNotEmpty),
                          ...?_result?.historicalSales.map(
                            (sale) =>
                                sale.propertyTitleCurrent ??
                                sale.propertyNameSnapshot,
                          ),
                        }.where((title) => title.isNotEmpty).toList(),
                  itemLabel: (s) => s,
                  onChanged: (v) {
                    setState(() => _selectedProperty = v);
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  const Text('  ', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _loadReport,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('Terapkan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _brown,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _fromDate = null;
                            _toDate = null;
                            _selectedStatus = null;
                            _selectedPaymentMethod = null;
                            _selectedProperty = null;
                          });
                          _loadReport();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Reset'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return SummaryMetricCardGrid(
      cards: [
        SummaryMetricCard(
          accentColor: const Color(0xFF6F3212),
          title: 'Total Penjualan',
          value: '$_totalTransactions',
          subtitle: 'Transaksi sukses',
        ),
        SummaryMetricCard(
          accentColor: const Color(0xFF9B602B),
          title: 'Unit Terjual',
          value: '$_totalPropertiesSold',
          subtitle: 'Transaksi selesai',
        ),
        SummaryMetricCard(
          accentColor: const Color(0xFF8A4B23),
          title: 'Pembeli Bertransaksi',
          value: '$_totalBuyers',
          subtitle: 'Pembeli unik',
        ),
        SummaryMetricCard(
          accentColor: const Color(0xFF6F3212),
          title: 'Total Pendapatan',
          value: _formatCurrency(_totalRevenue),
          subtitle:
              'Perlu tinjauan: $_paymentReviewTransactions; nominal terverifikasi ${_formatCurrency(_paymentReviewRevenue)}',
        ),
      ],
    );
  }

  Widget _buildTransactionTable() {
    final rows = _pagedCanonicalTransactions;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _brown,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: const [
                _TableHeader(label: 'Tanggal', flex: 2),
                _TableHeader(label: 'Invoice', flex: 2),
                _TableHeader(label: 'Pembeli', flex: 3),
                _TableHeader(label: 'Properti', flex: 3),
                _TableHeader(label: 'Metode Pembayaran', flex: 3),
                _TableHeader(label: 'Nilai', flex: 2),
                _TableHeader(label: 'Status', flex: 2),
                Expanded(flex: 1, child: SizedBox.shrink()),
              ],
            ),
          ),

          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Text(
                  'Tidak ada data transaksi',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...rows.asMap().entries.map((entry) {
              return _RecapTransactionRow(
                transaction: entry.value,
                isEven: entry.key.isEven,
                statusLabels: _statusLabels,
                statusColors: _statusColors,
                formatCurrency: _formatCurrency,
                formatDate: _formatDate,
                onViewDetail: entry.value.order == null
                    ? () => _openHistoricalDetail(entry.value.historicalSale!)
                    : () => _openDetail(entry.value.order!),
              );
            }),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text(
                  'Menampilkan '
                  'Menampilkan ${_canonicalTransactions.length} transaksi',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    if (_totalPages <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: _currentPage > 1
              ? () => setState(() => _currentPage--)
              : null,
        ),
        ...List.generate(_totalPages.clamp(0, 7), (i) {
          final page = i + 1;
          final isActive = page == _currentPage;
          return GestureDetector(
            onTap: () => setState(() => _currentPage = page),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isActive ? _brown : Colors.white,
                border: Border.all(color: isActive ? _brown : _border),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                '$page',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.white : Colors.black87,
                ),
              ),
            ),
          );
        }),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: _currentPage < _totalPages
              ? () => setState(() => _currentPage++)
              : null,
        ),
      ],
    );
  }

  void _openDetail(PurchaseOrderModel tx) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TransactionDetailPage(transaction: tx)),
    );
  }

  void _openHistoricalDetail(HistoricalSale sale) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PurchaseDetailPage(purchaseId: sale.id, historicalSale: sale),
      ),
    );
  }

  Future<void> _exportToExcel() async {
    if (_canonicalTransactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diexport')),
      );
      return;
    }

    try {
      var excelObj = Excel.createExcel();
      String sheetName = 'Laporan Penjualan';
      excelObj.rename('Sheet1', sheetName);
      var sheet = excelObj[sheetName];

      // Add Headers
      sheet.appendRow([
        TextCellValue('Tanggal'),
        TextCellValue('Nomor Invoice'),
        TextCellValue('Nama Pembeli'),
        TextCellValue('WhatsApp'),
        TextCellValue('Email'),
        TextCellValue('Alamat'),
        TextCellValue('Properti'),
        TextCellValue('Tipe'),
        TextCellValue('Metode Pembayaran'),
        TextCellValue('Nilai'),
        TextCellValue('Status'),
      ]);

      // Add Rows
      for (var tx in _filteredTransactions) {
        final invoiceNum = _getInvoiceNumber(tx);
        final statusLabel = _statusLabels[tx.status] ?? tx.status;
        sheet.appendRow([
          TextCellValue(_formatDate(tx.createdAt)),
          TextCellValue(invoiceNum),
          TextCellValue(_cleanBuyerName(tx.buyerNameSnapshot) ?? ''),
          TextCellValue(tx.buyerPhoneSnapshot ?? ''),
          TextCellValue(tx.buyerEmail ?? ''),
          TextCellValue(tx.buyerAddress ?? ''),
          TextCellValue(tx.propertyTitle),
          TextCellValue(tx.propertyType ?? ''),
          TextCellValue(tx.paymentMethod),
          DoubleCellValue((tx.totalPrice ?? 0.0).toDouble()),
          TextCellValue(statusLabel),
        ]);
      }
      for (final sale in _filteredHistoricalSales) {
        final buyer = _buyerRecordForSale(sale);
        sheet.appendRow([
          TextCellValue(_formatDate(sale.transactionDate?.toIso8601String())),
          TextCellValue('HIS-${sale.id}'),
          TextCellValue(
            _cleanBuyerName(sale.buyerFullName ?? buyer?.fullName) ?? '',
          ),
          TextCellValue(sale.buyerPhone ?? buyer?.phone ?? ''),
          TextCellValue(buyer?.email ?? ''),
          TextCellValue(buyer?.address ?? ''),
          TextCellValue(sale.propertyTitleCurrent ?? sale.propertyNameSnapshot),
          TextCellValue(''),
          TextCellValue(sale.paymentMethod ?? ''),
          DoubleCellValue((sale.transactionValue ?? 0).toDouble()),
          TextCellValue(sale.statusLabel),
        ]);
      }

      final bytes = excelObj.save();
      if (bytes != null) {
        await downloadFile(
          bytes: Uint8List.fromList(bytes),
          fileName:
              'Laporan_Penjualan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan Excel berhasil diunduh')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal export Excel: $e')));
    }
  }

  Future<Uint8List> _generatePdfReport() async {
    final pdf = pw.Document(title: 'Laporan Penjualan Properti');
    final baseFont = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();
    final now = DateTime.now();
    final totalRevenueText = _formatCurrency(_totalRevenue);
    final periodStart = _loadedFromDate;
    final periodEnd = _loadedToDate;
    final periodLabel = periodStart == null && periodEnd == null
        ? 'Semua periode'
        : [
            if (periodStart != null) _formatDate(periodStart.toIso8601String()),
            if (periodEnd != null) _formatDate(periodEnd.toIso8601String()),
          ].join(' - ');
    final tableRows = <pw.TableRow>[];
    var rowIndex = 0;

    void addRow({
      required String date,
      required String invoice,
      required String buyer,
      required String property,
      required String payment,
      required String amount,
      required String status,
    }) {
      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: rowIndex.isEven
                ? PdfColors.white
                : PdfColor.fromHex('#FFFBF7'),
          ),
          children: [
            _pdfTd(date),
            _pdfTd(invoice),
            _pdfTd(buyer),
            _pdfTd(property),
            _pdfTd(payment),
            _pdfTd(amount),
            _pdfTd(status),
          ],
        ),
      );
      rowIndex++;
    }

    for (final tx in _filteredTransactions) {
      addRow(
        date: _formatDate(tx.createdAt),
        invoice: _getInvoiceNumber(tx),
        buyer: _cleanBuyerName(tx.buyerNameSnapshot) ?? '-',
        property: tx.propertyTitle,
        payment: tx.paymentMethod,
        amount: _formatCurrency((tx.totalPrice ?? 0).toDouble()),
        status: _statusLabels[tx.status] ?? tx.status,
      );
    }
    for (final sale in _filteredHistoricalSales) {
      final buyer = _buyerRecordForSale(sale);
      addRow(
        date: _formatDate(sale.transactionDate?.toIso8601String()),
        invoice: 'HIS-${sale.id}',
        buyer: _cleanBuyerName(sale.buyerFullName ?? buyer?.fullName) ?? '-',
        property: sale.propertyTitleCurrent ?? sale.propertyNameSnapshot,
        payment: sale.paymentMethod ?? '-',
        amount: _formatCurrency((sale.transactionValue ?? 0).toDouble()),
        status: sale.statusLabel,
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
          theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
        ),
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 14),
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                color: PdfColor.fromHex('#7A3B1E'),
                width: 1,
              ),
            ),
          ),
          child: pw.Row(
            children: [
              pw.Container(
                width: 9,
                height: 9,
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#C99A43'),
                  shape: pw.BoxShape.circle,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                'PT. ASTANA KARYA BANDAWASA',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#7A3B1E'),
                ),
              ),
              pw.Spacer(),
              pw.Text(
                'ADMINISTRASI PENJUALAN PROPERTI',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Dokumen dibuat otomatis oleh Sistem Astana Karya.',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
        build: (context) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Laporan Penjualan Properti',
                    style: pw.TextStyle(
                      fontSize: 23,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#7A3B1E'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Ringkasan transaksi dan pendapatan properti',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'PERIODE LAPORAN',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    periodLabel,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Dicetak ${DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(now)} WIB',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          pw.Row(
            children: [
              pw.Expanded(
                child: _buildPdfSummaryCard(
                  'Total Transaksi',
                  '$_totalTransactions',
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildPdfSummaryCard(
                  'Unit Terjual',
                  '$_totalPropertiesSold',
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildPdfSummaryCard('Pembeli', '$_totalBuyers'),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildPdfSummaryCard(
                  'Total Pendapatan',
                  totalRevenueText,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 22),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Rincian Transaksi',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#7A3B1E'),
                ),
              ),
              pw.Text(
                '${tableRows.length} transaksi',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: pw.FlexColumnWidth(2.2),
              1: pw.FlexColumnWidth(2.5),
              2: pw.FlexColumnWidth(3.2),
              3: pw.FlexColumnWidth(4.5),
              4: pw.FlexColumnWidth(2.2),
              5: pw.FlexColumnWidth(2.7),
              6: pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#7A3B1E'),
                ),
                children: [
                  _pdfTh('Tanggal'),
                  _pdfTh('Invoice'),
                  _pdfTh('Pembeli'),
                  _pdfTh('Properti'),
                  _pdfTh('Pembayaran'),
                  _pdfTh('Nilai'),
                  _pdfTh('Status'),
                ],
              ),
              ...tableRows,
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildPdfSummaryCard(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#FFFBF7'),
        border: pw.Border.all(color: PdfColor.fromHex('#E7CCAE'), width: 0.8),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 7),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#7A3B1E'),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfTh(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  pw.Widget _pdfTd(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey900),
      ),
    );
  }

  Future<void> _exportToPdf() async {
    if (_canonicalTransactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diexport')),
      );
      return;
    }

    try {
      final bytes = await _generatePdfReport();
      await downloadFile(
        bytes: bytes,
        fileName:
            'Laporan_Penjualan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan PDF berhasil diunduh')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal export PDF: $e')));
    }
  }

  Future<void> _printReport() async {
    if (_canonicalTransactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk dicetak')),
      );
      return;
    }

    try {
      final bytes = await _generatePdfReport();
      await Printing.layoutPdf(
        name:
            'Laporan_Penjualan_${DateFormat('yyyyMMdd').format(DateTime.now())}',
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mencetak laporan: $e')));
    }
  }
}

class _FooterActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FooterActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  final String label;
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;

  const _FilterField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFD9C4AE)),
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    style: TextStyle(
                      fontSize: 13,
                      color: value != null ? Colors.black87 : Colors.black38,
                    ),
                  ),
                ),
                Icon(icon, size: 16, color: Colors.black45),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownFilter<T> extends StatelessWidget {
  final String label;
  final T? value;
  final String placeholder;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?> onChanged;

  const _DropdownFilter({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<T>(
          initialValue: value,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFD9C4AE)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFD9C4AE)),
            ),
            isDense: true,
          ),
          hint: Text(placeholder, style: const TextStyle(fontSize: 13)),
          style: const TextStyle(fontSize: 13, color: Colors.black87),
          isExpanded: true,
          items: [
            DropdownMenuItem<T>(value: null, child: Text(placeholder)),
            ...items.map(
              (item) => DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  final String label;
  final int flex;
  const _TableHeader({required this.label, required this.flex});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

String? _cleanBuyerName(String? value) => value
    ?.trim()
    .replaceFirst(RegExp(r'^(?:(?:ibu|bapak)\s+)+', caseSensitive: false), '')
    .trim();

class _RecapTransactionRow extends StatelessWidget {
  final RecapTransaction transaction;
  final bool isEven;
  final Map<String, String> statusLabels;
  final Map<String, Color> statusColors;
  final String Function(double) formatCurrency;
  final String Function(String?, {bool withTime}) formatDate;
  final VoidCallback? onViewDetail;

  const _RecapTransactionRow({
    required this.transaction,
    required this.isEven,
    required this.statusLabels,
    required this.statusColors,
    required this.formatCurrency,
    required this.formatDate,
    required this.onViewDetail,
  });

  @override
  Widget build(BuildContext context) {
    final order = transaction.order;
    final sale = transaction.historicalSale;
    final buyerName = _cleanBuyerName(transaction.buyerName) ?? '-';
    final status = transaction.status;
    final statusLabel = sale != null
        ? sale.statusLabel
        : statusLabels[status] ?? status;
    final statusColor = statusColors[status] ?? Colors.grey;
    final imageUrl = order?.propertyImageUrl ?? sale?.propertyThumbnailUrl;
    final invoice = order == null ? '-' : _getInvoiceNumber(order);
    final paymentMethod = transaction.paymentMethod ?? '-';
    final date = transaction.date?.toIso8601String();

    return Container(
      color: isEven ? Colors.white : const Color(0xFFFFFBF6),
      child: InkWell(
        onTap: onViewDetail,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  formatDate(date),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(invoice, style: const TextStyle(fontSize: 12)),
              ),
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xFFF5E0C8),
                      child: Text(
                        buyerName == '-' ? '?' : buyerName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF7A3B1E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            buyerName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                          if (transaction.buyerPhone != null)
                            Text(
                              transaction.buyerPhone!,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5E0C8),
                        borderRadius: BorderRadius.circular(6),
                        image: imageUrl != null && imageUrl.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(imageUrl),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: imageUrl == null || imageUrl.isEmpty
                          ? const Icon(
                              Icons.home_rounded,
                              size: 18,
                              color: Color(0xFF7A3B1E),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        transaction.propertyName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  paymentMethod,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  formatCurrency(transaction.amount),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: onViewDetail == null
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          tooltip: 'Lihat detail',
                          onPressed: onViewDetail,
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            size: 26,
                          ),
                          style: IconButton.styleFrom(
                            foregroundColor: const Color(0xFF7A3B1E),
                            backgroundColor: const Color(0xFFF8EFE5),
                            minimumSize: const Size(36, 36),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _getInvoiceNumber(PurchaseOrderModel tx) {
  try {
    final dt = DateTime.parse(tx.createdAt ?? '').toLocal();
    final year = dt.year;
    final monthStr = dt.month.toString().padLeft(2, '0');
    final dayStr = dt.day.toString().padLeft(2, '0');
    final numStr = tx.id.toString().padLeft(4, '0');
    return 'INV/$year/$monthStr$dayStr/$numStr';
  } catch (_) {
    return 'INV/${DateTime.now().year}/${tx.id.toString().padLeft(4, '0')}';
  }
}
