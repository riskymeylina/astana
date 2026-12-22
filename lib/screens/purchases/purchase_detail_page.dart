import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../models/buyer_record_model.dart';
import '../../models/purchase_order_model.dart';
import '../../services/auth_service.dart';
import '../../services/invoice_pdf_service.dart';
import '../../services/purchase_service.dart';
import '../../utils/file_saver.dart';
import '../../widgets/property_image.dart';

class PurchaseDetailPage extends StatefulWidget {
  final int purchaseId;
  final HistoricalSale? historicalSale;

  const PurchaseDetailPage({
    super.key,
    required this.purchaseId,
    this.historicalSale,
  });

  @override
  State<PurchaseDetailPage> createState() => _PurchaseDetailPageState();
}

class _PurchaseDetailPageState extends State<PurchaseDetailPage> {
  final PurchaseService _purchaseService = PurchaseService();
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
  final NumberFormat _priceFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  bool _isLoading = true;
  bool _isCheckingMidtrans = false;
  bool _isSimulatingSandbox = false;
  bool _isDownloadingProof = false;
  String? _errorMessage;
  PurchaseOrderModel? _order;

  String get _userRole =>
      (AuthService().getSession()?['role']?.toString() ?? UserRoles.pembeli)
          .toLowerCase();

  bool get _isStaff => _userRole == UserRoles.staf;
  bool get _isAdmin => _userRole == UserRoles.admin;
  bool get _isHistorical => widget.historicalSale != null;

  Map<String, String>? get _qrRequestHeaders {
    final token = AuthService().getSession()?['token']?.toString();
    if (token == null || token.isEmpty) return null;
    return {'Authorization': 'Bearer $token'};
  }

  String _displayBuyerName(String value) => value
      .replaceFirst(
        RegExp(r'^(?:(?:ibu|bapak|bu|pak)\s+)+', caseSensitive: false),
        '',
      )
      .trim();

  @override
  void initState() {
    super.initState();
    _preparePage();
  }

  Future<void> _preparePage() async {
    await initializeDateFormatting('id_ID');
    if (_isHistorical) {
      if (!mounted) return;
      setState(() {
        _order = _orderFromHistoricalSale(widget.historicalSale!);
        _isLoading = false;
      });
    } else {
      await _loadOrder();
    }
  }

  Future<void> _loadOrder() async {
    if (_isHistorical) return;
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _purchaseService
          .getOrderDetail(widget.purchaseId)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () =>
                throw Exception('Koneksi timeout. Periksa jaringan Anda.'),
          );

      if (!mounted) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        setState(() {
          _errorMessage = _purchaseService.parseMessage(response.body);
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _order = _purchaseService.parseOrder(response.body);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  PurchaseOrderModel _orderFromHistoricalSale(HistoricalSale sale) {
    final status = sale.status == 'completed' ? 'confirmed' : sale.status;
    return PurchaseOrderModel(
      id: sale.id,
      buyerRecordId: sale.buyerRecordId,
      propertyId: sale.propertyId ?? 0,
      propertyTitle: sale.propertyTitleCurrent?.trim().isNotEmpty == true
          ? sale.propertyTitleCurrent!
          : sale.propertyNameSnapshot,
      propertyLocation: sale.propertyLocation ?? '',
      propertyThumbnailUrl: sale.propertyThumbnailUrl,
      propertyPrice: (sale.transactionValue ?? 0).toDouble(),
      paymentMethod: sale.paymentMethod ?? 'Dicatat admin',
      paymentAccountNumber: null,
      paymentAccountName: null,
      paymentBankNote: null,
      paymentAmount: (sale.transactionValue ?? 0).toDouble(),
      paymentDueAt: sale.transactionDate?.toIso8601String(),
      cancelledAt: null,
      buyerNameSnapshot: sale.buyerFullName ?? '',
      buyerPhoneSnapshot: sale.buyerPhone,
      buyerAddressSnapshot: sale.propertyLocation,
      notes: sale.notes,
      status: status,
      paymentProofUrl: null,
      paymentProofUploadedAt: null,
      processedByUserId: sale.recordedByUserId,
      processedByName: sale.recordedByName,
      rejectionReason: null,
      processedAt: sale.transactionDate?.toIso8601String(),
      midtransOrderId: null,
      midtransTransactionId: null,
      midtransQrUrl: null,
      midtransPaymentStatus: status == 'confirmed' ? 'settlement' : null,
      midtransExpiryTime: null,
      createdAt: sale.transactionDate?.toIso8601String(),
      updatedAt: sale.updatedAt?.toIso8601String(),
    );
  }

  String _formatDate(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return '-';
    return _dateFormat.format(parsed.toLocal());
  }

  String _formatDateShort(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return '-';
    return DateFormat('dd MMM yyyy', 'id_ID').format(parsed.toLocal());
  }

  String _formatTime(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return '';
    return '${DateFormat('HH:mm', 'id_ID').format(parsed.toLocal())} WIB';
  }

  String _formatPrice(double value) => _priceFormat.format(value);

  Future<void> _confirmOrder(PurchaseOrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Konfirmasi Pembayaran',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Konfirmasi pembayaran untuk "${order.propertyTitle}" oleh ${_displayBuyerName(order.buyerNameSnapshot)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1F7A45),
            ),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Tampilkan loading
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF1F7A45)),
      ),
    );

    final response = await _purchaseService.updateOrderStatus(
      purchaseId: order.id,
      status: 'confirmed',
    );

    if (!mounted) return;
    Navigator.of(context).pop(); // tutup loading

    if (response.statusCode >= 200 && response.statusCode < 300) {
      await _loadOrder();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: const Color(0xFFF0FFF5),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F7A45).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 40,
                    color: Color(0xFF1F7A45),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pesanan Dikonfirmasi!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A3A2A),
                    fontFamily: 'TomatoGrotesk',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pemesanan "${order.propertyTitle}" berhasil dikonfirmasi. Status pesanan telah diperbarui.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF3D6B50),
                    height: 1.5,
                    fontFamily: 'TomatoGrotesk',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F7A45),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontFamily: 'TomatoGrotesk',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_purchaseService.parseMessage(response.body)),
          backgroundColor: const Color(0xFFC0392B),
        ),
      );
    }
  }

  Future<void> _checkMidtransStatus() async {
    final order = _order;
    if (order == null) return;

    setState(() => _isCheckingMidtrans = true);
    try {
      final resp = await _purchaseService.checkMidtransStatus(order.id);
      if (!mounted) return;

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        final status = body['status'] as String? ?? '';
        final message = body['message'] as String? ?? 'Status diperbarui';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: status == 'confirmed'
                ? const Color(0xFF1F7A45)
                : const Color(0xFF1E5FAF),
          ),
        );
        await _loadOrder();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_purchaseService.parseMessage(resp.body)),
            backgroundColor: const Color(0xFFC0392B),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengecek status: $e'),
          backgroundColor: const Color(0xFFC0392B),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isCheckingMidtrans = false);
      }
    }
  }

  Future<void> _simulateSandboxPayment() async {
    final order = _order;
    if (order == null || !order.isSandboxQrDemo || !order.isPendingPayment) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Simulasi pembayaran Sandbox'),
        content: const Text(
          'Ini hanya untuk pengujian. Tidak ada uang yang dibayarkan dan status simulasi tidak dihitung sebagai pendapatan. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Simulasikan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSimulatingSandbox = true);
    try {
      final response = await _purchaseService.simulateMidtransPayment(order.id);
      if (!mounted) return;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final message = _purchaseService.parseMessage(response.body);
        await _loadOrder();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFF8B5E16),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_purchaseService.parseMessage(response.body)),
            backgroundColor: const Color(0xFFC0392B),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menjalankan simulasi: $error'),
          backgroundColor: const Color(0xFFC0392B),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSimulatingSandbox = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8F1), Color(0xFFFBE4D3)],
          ),
        ),
        child: _buildScaffoldBody(),
      ),
    );
  }

  Widget _buildScaffoldBody() {
    if (_isLoading) return _buildLoadingState();
    if (_errorMessage != null) return _buildErrorState();
    final order = _order;
    if (order == null) return _buildEmptyState();
    return _buildContent(order);
  }

  // ── LOADING STATE ────────────────────────────────────────────────────────────
  Widget _buildLoadingState() {
    return Column(
      children: [
        _buildHeroBanner(null),
        const Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Color(0xFF8B4513),
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Memuat detail pemesanan...',
                  style: TextStyle(fontSize: 14, color: Color(0xFF8A7563)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── ERROR STATE ──────────────────────────────────────────────────────────────
  Widget _buildErrorState() {
    return Column(
      children: [
        _buildHeroBanner(null),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFE0D6)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE8E6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.wifi_off_rounded,
                        color: Color(0xFFC0392B),
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Gagal memuat data',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF888888),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _loadOrder,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF8B4513),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text(
                        'Coba lagi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── EMPTY STATE ──────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Column(
      children: [
        _buildHeroBanner(null),
        const Expanded(
          child: Center(
            child: Text(
              'Data pemesanan tidak ditemukan.',
              style: TextStyle(color: Color(0xFF888888)),
            ),
          ),
        ),
      ],
    );
  }

  // ── HERO BANNER ──────────────────────────────────────────────────────────────
  Widget _buildHeroBanner(PurchaseOrderModel? order) {
    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5C1E04), Color(0xFF8F4E1E)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5C1E04).withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Detail Pemesanan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFamily: 'TomatoGrotesk',
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (order != null) ...[
                    const Text(
                      'Informasi lengkap mengenai transaksi pemesanan properti',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEED9C4),
                        height: 1.3,
                        fontFamily: 'TomatoGrotesk',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ] else
                    const Text(
                      'Memuat informasi...',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEED9C4),
                        fontFamily: 'TomatoGrotesk',
                      ),
                    ),
                ],
              ),
            ),
            if (order != null) ...[
              const SizedBox(width: 12),
              _buildStatusBadge(order.status),
            ],
          ],
        ),
      ),
    );
  }

  // ── MAIN CONTENT ─────────────────────────────────────────────────────────────
  Widget _buildContent(PurchaseOrderModel order) {
    return Column(
      children: [
        _buildHeroBanner(order),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadOrder,
            color: const Color(0xFF8B4513),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
                  children: [
                    _buildPropertyCard(order),
                    const SizedBox(height: 14),
                    _buildTransactionSummaryCard(order),
                    const SizedBox(height: 14),
                    if (isWide)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _buildBuyerCard(order)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _buildPaymentCard(
                                order,
                                isCompact: constraints.maxWidth < 1120,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      _buildBuyerCard(order),
                      const SizedBox(height: 14),
                      _buildPaymentCard(order, isCompact: true),
                    ],
                    const SizedBox(height: 14),
                    _buildTransactionHistoryCard(order),
                    if (!_isHistorical) ...[
                      const SizedBox(height: 14),
                      if (!order.shouldDisplayPaymentQr) _buildProofCard(order),
                      const SizedBox(height: 20),
                      _buildActionButtons(order),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ── PROPERTI INFO CARD ───────────────────────────────────────────────────────
  Widget _buildPropertyCard(PurchaseOrderModel order) {
    return _Card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 680;
          final imageUrl = order.propertyThumbnailUrl?.trim() ?? '';
          final imageWidth = isCompact ? double.infinity : 200.0;
          final imageHeight = isCompact ? 190.0 : 166.0;
          final qrPreview = order.shouldDisplayPaymentQr
              ? _buildPaymentQrPreview(order)
              : null;
          final image = ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: PropertyImage(
              imageUrl: imageUrl,
              width: imageWidth,
              height: imageHeight,
              fit: BoxFit.cover,
              placeholder: _ImgFallback(width: imageWidth, height: imageHeight),
            ),
          );
          final propertyDetails = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.propertyTitle,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF321B10),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 7),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 17,
                    color: Color(0xFF9A5A2A),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.propertyLocation,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xFF70594A),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: Color(0xFFF0E1D2)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _PaymentDetailCol(
                      icon: Icons.calendar_month_outlined,
                      label: 'Tanggal Pemesanan',
                      value: _formatDateShort(order.createdAt),
                      sub: _formatTime(order.createdAt),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 42,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: const Color(0xFFE9D7BF),
                  ),
                  Expanded(
                    child: _PaymentDetailCol(
                      icon: Icons.person_outline_rounded,
                      label: 'Pembeli',
                      value: _displayBuyerName(order.buyerNameSnapshot),
                      sub: order.buyerPhoneSnapshot ?? '',
                    ),
                  ),
                ],
              ),
            ],
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: imageHeight,
                  child: image,
                ),
                const SizedBox(height: 16),
                propertyDetails,
                if (qrPreview != null) ...[
                  const SizedBox(height: 16),
                  Center(child: qrPreview),
                ],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              image,
              const SizedBox(width: 20),
              Expanded(child: propertyDetails),
              if (qrPreview != null) ...[const SizedBox(width: 16), qrPreview],
            ],
          );
        },
      ),
    );
  }

  Widget _buildPaymentQrPreview(PurchaseOrderModel order) {
    final qrUrl = (order.midtransQrUrl ?? '').trim();
    return Container(
      width: 184,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E1D2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'QR PEMBAYARAN',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Color(0xFF8B4513),
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 148,
            height: 148,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: qrUrl.isEmpty
                ? const Center(
                    child: Text(
                      'QRIS belum tersedia',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Color(0xFF8A7563)),
                    ),
                  )
                : Image.network(
                    qrUrl,
                    headers: _qrRequestHeaders,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF8B4513),
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => const Center(
                      child: Text(
                        'QRIS gagal dimuat',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8A7563),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            qrUrl.isEmpty
                ? 'Muat ulang pesanan untuk memeriksa QR.'
                : 'Pindai dengan mobile banking atau e-wallet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              height: 1.35,
              color: Color(0xFF70594A),
            ),
          ),
        ],
      ),
    );
  }

  // ── RINGKASAN TRANSAKSI CARD ─────────────────────────────────────────────────
  Widget _buildTransactionSummaryCard(PurchaseOrderModel order) {
    final dateLabel = order.isConfirmed
        ? 'Tanggal Pembayaran'
        : order.isCancelled
        ? 'Tanggal Pembatalan'
        : order.isPaymentUploaded || order.isPaymentReview
        ? 'Tanggal Verifikasi'
        : 'Batas Pembayaran';
    final dateValue = order.isConfirmed
        ? order.processedAt ?? order.updatedAt ?? order.createdAt
        : order.isCancelled
        ? order.cancelledAt ?? order.updatedAt ?? order.createdAt
        : order.isPaymentUploaded
        ? order.paymentProofUploadedAt ?? order.updatedAt ?? order.createdAt
        : order.isPaymentReview
        ? order.updatedAt ?? order.createdAt
        : order.paymentDueAt ?? order.createdAt;

    return _Card(
      title: 'Ringkasan Transaksi',
      titleIcon: Icons.receipt_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          Widget metric({
            required IconData icon,
            required String label,
            required String value,
            bool emphasized = false,
          }) {
            return Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 14, color: const Color(0xFF9A5A2A)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF806C5D),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: emphasized ? 24 : 15,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF4A2508),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );
          }

          final details = constraints.maxWidth >= 560
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    metric(
                      icon: Icons.payments_outlined,
                      label: 'Total Harga',
                      value: _formatPrice(order.propertyPrice),
                      emphasized: true,
                    ),
                    Container(
                      width: 1,
                      height: 54,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: const Color(0xFFE9D7BF),
                    ),
                    metric(
                      icon: Icons.credit_card_outlined,
                      label: 'Metode Pembayaran',
                      value: order.paymentMethod,
                    ),
                    Container(
                      width: 1,
                      height: 54,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: const Color(0xFFE9D7BF),
                    ),
                    metric(
                      icon: Icons.calendar_month_outlined,
                      label: dateLabel,
                      value: _formatDate(dateValue),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _DataRow(
                      icon: Icons.payments_outlined,
                      label: 'Total Harga',
                      value: _formatPrice(order.propertyPrice),
                    ),
                    _DataRow(
                      icon: Icons.credit_card_outlined,
                      label: 'Metode Pembayaran',
                      value: order.paymentMethod,
                    ),
                    _DataRow(
                      icon: Icons.calendar_month_outlined,
                      label: dateLabel,
                      value: _formatDate(dateValue),
                    ),
                  ],
                );

          return Column(
            children: [
              details,
              if ((order.notes ?? '').trim().isNotEmpty)
                _DataRow(
                  icon: Icons.notes_outlined,
                  label: 'Catatan',
                  value: order.notes!,
                ),
            ],
          );
        },
      ),
    );
  }

  // ── INFORMASI PEMBAYARAN CARD ────────────────────────────────────────────────
  Widget _buildPaymentCard(
    PurchaseOrderModel order, {
    required bool isCompact,
  }) {
    final isQris = order.isQris;
    final paymentStatusLabel = order.isConfirmed
        ? 'Pembayaran berhasil (${isQris ? 'QRIS' : 'Tunai'})'
        : order.isCancelled
        ? 'Pemesanan dibatalkan'
        : order.isRejected
        ? 'Pembayaran ditolak'
        : order.isPaymentReview
        ? 'Sedang diverifikasi'
        : order.isPaymentUploaded
        ? 'Bukti diunggah'
        : isQris
        ? order.midtransDisplayStatus
        : 'Menunggu Kasir';
    final paymentStatusStyle = _resolveStatus(order.reportStatus);
    final canCheckQrisStatus =
        order.shouldDisplayPaymentQr && !_isStaff && !_isAdmin;
    final totalAmount = order.payableAmount;
    final canDownloadProof =
        (_isStaff || _isAdmin) &&
        !_isHistorical &&
        order.isConfirmed &&
        !order.isSandboxTransaction;
    final paymentTotal = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Total Pembayaran',
          style: TextStyle(fontSize: 11, color: Color(0xFF70594A)),
        ),
        const SizedBox(height: 3),
        Text(
          _formatPrice(totalAmount),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF8B4513),
          ),
        ),
        if (order.isSandboxQrDemo && order.hasSandboxQrisAmountDifference) ...[
          const SizedBox(height: 4),
          Text(
            'Nominal QR Sandbox: ${_formatPrice(order.midtransGrossAmount!)} (untuk uji coba)',
            style: const TextStyle(fontSize: 10, color: Color(0xFF8A7563)),
          ),
        ],
      ],
    );

    return _Card(
      title: 'Informasi Pembayaran',
      titleIcon: isQris
          ? Icons.qr_code_scanner_rounded
          : Icons.payments_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: paymentStatusStyle.bg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  paymentStatusStyle.icon ?? Icons.info_outline_rounded,
                  size: 14,
                  color: paymentStatusStyle.fg,
                ),
                const SizedBox(width: 6),
                Text(
                  paymentStatusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: paymentStatusStyle.fg,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isCompact) ...[
            paymentTotal,
            if (canDownloadProof) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _downloadProofButton(order),
              ),
            ],
          ] else
            Row(
              children: [
                Expanded(child: paymentTotal),
                if (canDownloadProof) _downloadProofButton(order),
              ],
            ),
          if (canCheckQrisStatus) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isCheckingMidtrans ? null : _checkMidtransStatus,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF8B4513),
                side: const BorderSide(color: Color(0xFFB87943)),
                shape: const StadiumBorder(),
              ),
              icon: _isCheckingMidtrans
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 15),
              label: Text(
                _isCheckingMidtrans
                    ? 'Memeriksa status...'
                    : 'Cek Status Pembayaran',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _downloadProofButton(PurchaseOrderModel order) {
    return OutlinedButton.icon(
      onPressed: _isDownloadingProof
          ? null
          : () => _downloadTransactionProof(order),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF8B4513),
        side: const BorderSide(color: Color(0xFFB87943)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      icon: _isDownloadingProof
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_rounded, size: 15),
      label: const Text(
        'Unduh Bukti Transaksi',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildTransactionHistoryCard(PurchaseOrderModel order) {
    final events = <MapEntry<String, String?>>[
      MapEntry('Pesanan dibuat', order.createdAt),
      if (order.paymentProofUploadedAt != null)
        MapEntry('Bukti pembayaran diunggah', order.paymentProofUploadedAt),
      if (order.isConfirmed)
        MapEntry(
          'Pembayaran dikonfirmasi',
          order.processedAt ?? order.updatedAt,
        )
      else if (order.isPaymentReview)
        MapEntry('Pembayaran sedang diverifikasi', order.updatedAt)
      else if (order.isRejected)
        MapEntry('Pembayaran ditolak', order.processedAt ?? order.updatedAt)
      else if (order.isCancelled)
        MapEntry('Pemesanan dibatalkan', order.cancelledAt ?? order.updatedAt),
    ];

    return _Card(
      title: 'Riwayat Transaksi',
      titleIcon: Icons.history_rounded,
      child: Column(
        children: [
          for (var index = 0; index < events.length; index++)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == events.length - 1 ? 0 : 12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: Color(0xFF8B4513),
                        ),
                        if (index < events.length - 1)
                          Container(
                            width: 1,
                            height: 24,
                            color: const Color(0xFFE9D7BF),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          events[index].key,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF321B10),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(events[index].value),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF8A7563),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _downloadTransactionProof(PurchaseOrderModel order) async {
    setState(() => _isDownloadingProof = true);
    try {
      final bytes = await InvoicePdfService().buildTransactionProof(order);
      await downloadFile(
        bytes: bytes,
        fileName: 'bukti-transaksi-${order.id}.pdf',
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bukti transaksi berhasil diunduh.')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunduh bukti transaksi: $error')),
      );
    } finally {
      if (mounted) setState(() => _isDownloadingProof = false);
    }
  }

  // ── BUYER CARD ────────────────────────────────────────────────────────────────
  Widget _buildBuyerCard(PurchaseOrderModel order) {
    Widget contactInfo(IconData icon, String value) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF9A5A2A)),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, color: Color(0xFF70594A)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return _Card(
      title: 'Data Pembeli',
      titleIcon: Icons.person_outline_rounded,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFD9B0),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _getInitials(order.buyerNameSnapshot),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF8E4E16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayBuyerName(order.buyerNameSnapshot),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        if ((order.buyerEmail ?? '').trim().isNotEmpty)
                          contactInfo(
                            Icons.mail_outline_rounded,
                            order.buyerEmail!.trim(),
                          ),
                        if ((order.buyerPhoneSnapshot ?? '').trim().isNotEmpty)
                          contactInfo(
                            Icons.phone_rounded,
                            order.buyerPhoneSnapshot!.trim(),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((order.buyerAddressSnapshot ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _DataRow(
              icon: Icons.location_on_outlined,
              label: 'Alamat',
              value: order.buyerAddressSnapshot!,
            ),
          ],
          if ((order.notes ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _DataRow(
              icon: Icons.notes_outlined,
              label: 'Catatan',
              value: order.notes!,
            ),
          ],
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'B';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // ── BUKTI & VERIFIKASI CARD ──────────────────────────────────────────────────
  Widget _buildProofCard(PurchaseOrderModel order) {
    if (order.isQris) {
      if (order.isConfirmed) {
        return _Card(
          title: 'Status Pembayaran QRIS',
          titleIcon: Icons.verified_rounded,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 34,
                    color: Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  order.isSandboxSimulated
                      ? 'Pesanan Selesai'
                      : 'Pembayaran QRIS Berhasil!',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: order.isSandboxSimulated
                        ? Color(0xFF8A5A00)
                        : Color(0xFF14532D),
                    fontFamily: 'TomatoGrotesk',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.isSandboxSimulated
                      ? 'Status pesanan diperbarui tanpa memproses pembayaran.'
                      : 'Transaksi QRIS telah terverifikasi secara realtime dan otomatis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: order.isSandboxSimulated
                        ? Color(0xFF8A5A00)
                        : Color(0xFF15803D),
                    fontFamily: 'TomatoGrotesk',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDCFCE7)),
                  ),
                  child: Column(
                    children: [
                      _DataRow(
                        icon: Icons.tag_rounded,
                        label: 'Order ID',
                        value: order.midtransOrderId ?? 'ASTANA-#${order.id}',
                      ),
                      if ((order.midtransTransactionId ?? '').isNotEmpty)
                        _DataRow(
                          icon: Icons.receipt_rounded,
                          label: 'Transaction ID',
                          value: order.midtransTransactionId!,
                        ),
                      _DataRow(
                        icon: Icons.event_available_rounded,
                        label: 'Waktu Verifikasi',
                        value: _formatDate(
                          order.processedAt ?? order.updatedAt,
                        ),
                      ),
                      _DataRow(
                        icon: Icons.monetization_on_outlined,
                        label: order.isSandboxSimulated
                            ? 'Total Pesanan'
                            : 'Total Lunas',
                        value: _formatPrice(order.payableAmount),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (order.isCancelled) {
        return _Card(
          title: 'Status Pembayaran',
          titleIcon: Icons.cancel_outlined,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.timer_off_outlined,
                  color: Color(0xFFDC2626),
                  size: 40,
                ),
                SizedBox(height: 8),
                Text(
                  'Pembayaran QRIS Kedaluwarsa',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF991B1B),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Waktu pembayaran QRIS telah melewati batas maksimal. Silakan buat pesanan baru.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
                ),
              ],
            ),
          ),
        );
      }

      if (order.isPaymentReview ||
          order.isPaymentUploaded ||
          order.isRejected) {
        final statusMessage = order.isRejected
            ? (order.rejectionReason ?? 'Pembayaran QRIS ditolak.')
            : order.isPaymentReview
            ? 'Pembayaran QRIS diterima dan sedang menunggu konfirmasi staf.'
            : 'Bukti pembayaran diterima dan sedang menunggu verifikasi staf.';
        return _Card(
          title: 'Status Pembayaran QRIS',
          titleIcon: order.isRejected
              ? Icons.cancel_outlined
              : Icons.hourglass_top_rounded,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: order.isRejected
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: order.isRejected
                    ? const Color(0xFFFECACA)
                    : const Color(0xFFF4D9A6),
              ),
            ),
            child: Text(
              statusMessage,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: order.isRejected
                    ? const Color(0xFF991B1B)
                    : const Color(0xFF7A4A0A),
              ),
            ),
          ),
        );
      }

      // State: pending_payment QRIS
      final qrUrl = (order.midtransQrUrl ?? '').trim();
      final hasQrImage = qrUrl.isNotEmpty;

      return _Card(
        title: 'Pembayaran QRIS',
        titleIcon: Icons.qr_code_scanner_rounded,
        child: Column(
          children: [
            // Header badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F1FC),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 14,
                    color: Color(0xFF1E5FAF),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Pembayaran QRIS • QRIS Nasional',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E5FAF),
                      fontFamily: 'TomatoGrotesk',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Total Pembayaran Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E5FAF), Color(0xFF2A78D0)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'Total Pembayaran QRIS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFE5E8FF),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPrice(order.payableAmount),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // QR Code Container
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: hasQrImage
                        ? Image.network(
                            qrUrl,
                            headers: _qrRequestHeaders,
                            width: 220,
                            height: 220,
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const SizedBox(
                                width: 220,
                                height: 220,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFF1E5FAF),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => const SizedBox(
                              width: 220,
                              height: 220,
                              child: Center(
                                child: Text(
                                  'QRIS tidak dapat dimuat.\nCoba muat ulang pesanan.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox(
                            width: 220,
                            height: 220,
                            child: Center(
                              child: Text(
                                'QRIS Midtrans belum tersedia.\nJangan lakukan pembayaran sebelum QR muncul.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                  ),
                  if (hasQrImage) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Pindai QRIS dengan m-Banking atau E-Wallet apa pun',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                        fontFamily: 'TomatoGrotesk',
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'BCA • Mandiri • BRI • BNI • GoPay • OVO • DANA • ShopeePay',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF94A3B8),
                        fontFamily: 'TomatoGrotesk',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (hasQrImage && !_isStaff && !_isAdmin)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cara Pembayaran:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      order.isSandboxQrDemo
                          ? 'Transaksi ini hanya untuk pengujian Sandbox. Tekan tombol simulasi di bawah untuk mengubah status demo; jangan membayar dengan uang sungguhan.'
                          : '1. Buka aplikasi Mobile Banking atau E-Wallet Anda.\n'
                                '2. Pilih menu Scan QR / QRIS.\n'
                                '3. Scan kode QR di atas & pastikan nominal sesuai.\n'
                                '4. Setelah membayar, tekan tombol "Cek Status Pembayaran" di bawah.',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            if (!_isStaff && !_isAdmin) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isCheckingMidtrans || _isSimulatingSandbox
                      ? null
                      : _checkMidtransStatus,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1E5FAF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                    elevation: 2,
                  ),
                  icon: _isCheckingMidtrans
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    _isCheckingMidtrans
                        ? 'Memeriksa Status...'
                        : 'Cek Status Pembayaran',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              if (order.isSandboxQrDemo) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isCheckingMidtrans || _isSimulatingSandbox
                        ? null
                        : _simulateSandboxPayment,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5E16),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    icon: _isSimulatingSandbox
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.science_outlined, size: 18),
                    label: Text(
                      _isSimulatingSandbox
                          ? 'Memproses simulasi...'
                          : 'Simulasikan pembayaran (Sandbox)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Hanya untuk demo; bukan pembayaran atau pelunasan sungguhan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8A7563),
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    }

    if (order.isCash) {
      final isPaid = order.isConfirmed;
      return _Card(
        title: isPaid
            ? 'Pembayaran Tunai Dikonfirmasi'
            : 'Instruksi Pembayaran Tunai',
        titleIcon: Icons.payments_rounded,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isPaid
                    ? const Color(0xFFE8F6ED)
                    : const Color(0xFFFFF8E6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPaid ? Icons.check_circle_rounded : Icons.storefront_rounded,
                size: 32,
                color: isPaid
                    ? const Color(0xFF1F7A45)
                    : const Color(0xFF9A6700),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isPaid ? 'Pembayaran Tunai Lunas' : 'Bayar Tunai di Kantor Kasir',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isPaid
                  ? 'Pembayaran tunai telah diterima dan dikonfirmasi oleh staf kasir.'
                  : 'Silakan kunjungi kantor pemasaran kami untuk menyelesaikan pembayaran secara tunai.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF666666),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF0E1D2)),
              ),
              child: Column(
                children: [
                  _DataRow(
                    label: 'Lokasi Kasir',
                    value: 'Kantor Pemasaran Astana Karya',
                  ),
                  _DataRow(
                    label: 'Jam Buka',
                    value: '08:00 - 16:30 WIB (Setiap Hari)',
                  ),
                  _DataRow(
                    label: 'Batas Waktu',
                    value: _formatDate(order.paymentDueAt),
                  ),
                  _DataRow(
                    label: 'Total Tunai',
                    value: _formatPrice(order.payableAmount),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final hasProof = (order.paymentProofUrl ?? '').isNotEmpty;
    return _Card(
      title: 'Bukti & Verifikasi',
      titleIcon: Icons.verified_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Bukti Gambar (utama) ──
          if (hasProof) ...[
            GestureDetector(
              onTap: () => _showProofFullScreen(order.paymentProofUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Image.network(
                      order.paymentProofUrl!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _ImgFallback(
                        width: double.infinity,
                        height: 140,
                      ),
                    ),
                    // Overlay label "Ketuk untuk perbesar"
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.55),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.zoom_in_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Ketuk untuk perbesar',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 32,
                    color: Color(0xFFCCCCCC),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Bukti pembayaran belum diunggah',
                    style: TextStyle(fontSize: 13, color: Color(0xFF999999)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // ── Meta info ──
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaChip(
                label: 'Diunggah',
                value: _formatDate(order.paymentProofUploadedAt),
              ),
              _MetaChip(
                label: 'Diproses oleh',
                value: order.processedByName ?? '-',
              ),
              _MetaChip(
                label: 'Tanggal proses',
                value: _formatDate(order.processedAt),
              ),
            ],
          ),

          // ── Alasan penolakan ──
          if ((order.rejectionReason ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFCE8E6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF7C1C1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.cancel_outlined,
                        size: 14,
                        color: Color(0xFFC0392B),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Alasan Penolakan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC0392B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.rejectionReason!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF791F1F),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── TOMBOL AKSI ──────────────────────────────────────────────────────────────
  Widget _buildActionButtons(PurchaseOrderModel order) {
    final canConfirm =
        _isStaff &&
        (order.status == 'payment_uploaded' ||
            order.status == 'payment_review' ||
            ((order.paymentMethod == 'Cash Payment' ||
                    order.paymentMethod == 'QRIS') &&
                order.status == 'pending_payment'));
    final showUploadProof = !_isStaff && !_isAdmin && order.canUploadProof;
    final isReupload = order.isRejected;

    final syncButton = FilledButton.icon(
      onPressed: _isLoading ? null : () => _loadOrder(),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF1E5FAF),
        foregroundColor: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x401E5FAF),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
      ),
      icon: _isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.sync_rounded, size: 17),
      label: const Text(
        'Sinkronisasi',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
    final checkPaymentButton = FilledButton.icon(
      onPressed: _isCheckingMidtrans ? null : _checkMidtransStatus,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF9A5A2A),
        foregroundColor: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x409A5A2A),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
      ),
      icon: _isCheckingMidtrans
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.search_rounded, size: 17),
      label: Text(
        _isCheckingMidtrans ? 'Memeriksa...' : 'Cek Pembayaran',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
    final confirmButton = FilledButton.icon(
      onPressed: _isCheckingMidtrans || _isLoading
          ? null
          : () => _confirmOrder(order),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF1F7A45),
        foregroundColor: Colors.white,
        elevation: 3,
        shadowColor: const Color(0x401F7A45),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
      ),
      icon: const Icon(Icons.verified_rounded, size: 18),
      label: Text(
        order.isCash ? 'Konfirmasi Tunai' : 'Konfirmasi Pembayaran',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canConfirm) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final buttons = <Widget>[
                if (_isStaff && order.isQris) syncButton,
                if (_isStaff && order.isQris) checkPaymentButton,
                confirmButton,
              ];
              final showSideBySide =
                  buttons.length == 3 && constraints.maxWidth >= 780;
              final buttonWidth = showSideBySide
                  ? (constraints.maxWidth - 24) / 3
                  : constraints.maxWidth;

              return Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (final button in buttons)
                    SizedBox(width: buttonWidth, child: button),
                ],
              );
            },
          ),
        ] else if (showUploadProof) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                '/upload-payment',
                arguments: order,
              ).then((_) => _loadOrder()),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1E5FAF),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                isReupload ? Icons.refresh_rounded : Icons.upload_file_rounded,
                size: 16,
              ),
              label: Text(
                isReupload
                    ? 'Upload Ulang Bukti Pembayaran'
                    : 'Upload Bukti Pembayaran',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ── STATUS BADGE ─────────────────────────────────────────────────────────────
  Widget _buildStatusBadge(String status) {
    final style = _resolveStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.fg),
          const SizedBox(width: 5),
          Text(
            style.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: style.fg,
            ),
          ),
        ],
      ),
    );
  }

  void _showProofFullScreen(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Center(
                    child: Text(
                      'Gagal memuat gambar',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── STATUS HELPER ────────────────────────────────────────────────────────────
class _StatusStyle {
  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;
  const _StatusStyle({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });
}

_StatusStyle _resolveStatus(String status) {
  switch (status) {
    case 'confirmed':
      return const _StatusStyle(
        label: 'Dikonfirmasi',
        bg: Color(0xFFE6F6EC),
        fg: Color(0xFF1F7A45),
        icon: Icons.check_circle_outline_rounded,
      );
    case 'rejected':
      return const _StatusStyle(
        label: 'Ditolak',
        bg: Color(0xFFFCE8E6),
        fg: Color(0xFFC0392B),
        icon: Icons.cancel_outlined,
      );
    case 'cancelled':
      return const _StatusStyle(
        label: 'Dibatalkan',
        bg: Color(0xFFF1F1F1),
        fg: Color(0xFF6B7280),
        icon: Icons.do_not_disturb_on_outlined,
      );
    case 'payment_uploaded':
      return const _StatusStyle(
        label: 'Bukti Diunggah',
        bg: Color(0xFFE3EFFD),
        fg: Color(0xFF1E5FAF),
        icon: Icons.cloud_upload_outlined,
      );
    case 'payment_review':
      return const _StatusStyle(
        label: 'Sedang Diverifikasi',
        bg: Color(0xFFFFF3E0),
        fg: Color(0xFFE65C00),
        icon: Icons.remove_red_eye_outlined,
      );
    default:
      return const _StatusStyle(
        label: 'Menunggu Pembayaran',
        bg: Color(0xFFFFF3D9),
        fg: Color(0xFF9A6700),
        icon: Icons.hourglass_empty_rounded,
      );
  }
}

// ── REUSABLE WIDGETS ─────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final String? title;
  final IconData? titleIcon;
  final Widget child;

  const _Card({this.title, this.titleIcon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFEFC), Color(0xFFFFF7EF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF2D8C4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x149A5A2A),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Row(
                children: [
                  if (titleIcon != null) ...[
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFA85F2D), Color(0xFF75310F)],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(titleIcon!, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF4A2508),
                        fontFamily: 'TomatoGrotesk',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(18, title == null ? 18 : 14, 18, 18),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;

  const _DataRow({this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: const Color(0xFFCB7D2A)),
            const SizedBox(width: 10),
          ],

          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
            ),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentDetailCol extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;
  final String sub;
  const _PaymentDetailCol({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: const Color(0xFF888888)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF888888),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (sub.isNotEmpty)
            Text(
              sub,
              style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
            ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetaChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF8F1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEEE0D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF8A6A48),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.trim().isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3A2B1F),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImgFallback extends StatelessWidget {
  final double width;
  final double height;

  const _ImgFallback({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width == double.infinity ? null : width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFE8C7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.home_work_rounded, color: Color(0xFF8F4E1E)),
    );
  }
}
