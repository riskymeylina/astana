import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../models/purchase_order_model.dart';
import '../../widgets/braga_page_header.dart';
import '../../services/invoice_pdf_service.dart';

class TransactionDetailPage extends StatelessWidget {
  final PurchaseOrderModel transaction;

  const TransactionDetailPage({super.key, required this.transaction});

  static const _brown = Color(0xFF7A3B1E);
  static const _border = Color(0xFFE7CCAE);
  static const _bg = Color(0xFFFFF8F0);

  String _formatCurrency(double amount) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);

  String _formatDate(String? raw, {bool withTime = false}) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final dt = DateTime.parse(raw).toLocal();
      if (withTime) {
        return '${DateFormat('dd MMM yyyy', 'id_ID').format(dt)}, '
            '${DateFormat('HH:mm').format(dt)} WIB';
      }
      return DateFormat('dd MMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      return raw;
    }
  }

  String get _invoiceNumber {
    try {
      final dt = DateTime.parse(transaction.createdAt ?? '').toLocal();
      final year = dt.year;
      final monthStr = dt.month.toString().padLeft(2, '0');
      final dayStr = dt.day.toString().padLeft(2, '0');
      final numStr = transaction.id.toString().padLeft(4, '0');
      return 'INV/$year/$monthStr$dayStr/$numStr';
    } catch (_) {
      return 'INV/${DateTime.now().year}/${transaction.id.toString().padLeft(4, '0')}';
    }
  }

  Map<String, String> get _statusLabels => const {
    'confirmed': 'Terjual',
    'pending_payment': 'Pending',
    'payment_uploaded': 'Dipesan',
    'payment_review': 'Dipesan',
    'rejected': 'Ditolak',
    'cancelled': 'Dibatalkan',
  };

  Map<String, Color> get _statusColors => const {
    'confirmed': Color(0xFF1B874B),
    'pending_payment': Color(0xFF1967D2),
    'payment_uploaded': Color(0xFFCB7D2A),
    'payment_review': Color(0xFFCB7D2A),
    'rejected': Color(0xFFC74C4C),
    'cancelled': Color(0xFF6C6C6C),
  };

  void _showProofFullScreen(BuildContext context, String url, String title) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              tooltip: 'Tutup',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
        body: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          boundaryMargin: const EdgeInsets.all(double.infinity),
          child: Center(
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white70),
                    ),
              errorBuilder: (_, _, _) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_rounded,
                    size: 56,
                    color: Colors.white54,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Gagal memuat bukti transfer',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          BragaPageHeader(
            title: 'Detail Transaksi',
            subtitle: 'Informasi pembayaran dan dokumen transaksi properti',
            showBackButton: true,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 760;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPropertyCard(tx, compact: compact),
                      const SizedBox(height: 16),
                      _buildTransactionSummaryCard(tx),
                      const SizedBox(height: 16),
                      if (compact) ...[
                        _buildBuyerCard(tx),
                        const SizedBox(height: 16),
                        _buildPaymentCard(tx),
                      ] else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _buildBuyerCard(tx)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildPaymentCard(tx)),
                            ],
                          ),
                        ),
                      if (tx.isCash) ...[
                        const SizedBox(height: 16),
                        _buildCashReceiptCard(context, tx),
                      ],
                      const SizedBox(height: 16),
                      _buildHistoryCard(tx),
                    ],
                  ),
                );
              },
            ),
          ),
          _buildBottomActionBar(context),
        ],
      ),
    );
  }

  Widget _buildPropertyCard(PurchaseOrderModel tx, {required bool compact}) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: compact ? double.infinity : 210,
        height: compact ? 190 : 170,
        color: const Color(0xFFF5E0C8),
        child: tx.propertyImageUrl == null || tx.propertyImageUrl!.isEmpty
            ? const Icon(Icons.home_work_rounded, size: 48, color: _brown)
            : Image.network(
                tx.propertyImageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.home_work_rounded, size: 48, color: _brown),
                ),
              ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tx.propertyTitle,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF321B10),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            _StatusBadge(
              label: _statusLabels[tx.status] ?? tx.status,
              color: _statusColors[tx.status] ?? Colors.grey,
            ),
          ],
        ),
        if (tx.propertyLocation.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 17, color: _brown),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tx.propertyLocation,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ),
            ],
          ),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: Color(0xFFF0E1D2)),
        ),
        Wrap(
          spacing: 22,
          runSpacing: 12,
          children: [
            _PropertyMeta(
              icon: Icons.calendar_month_outlined,
              label: 'Tanggal Pemesanan',
              value: _formatDate(tx.createdAt, withTime: true),
            ),
            _PropertyMeta(
              icon: Icons.person_outline_rounded,
              label: 'Pembeli',
              value: tx.buyerNameSnapshot,
            ),
          ],
        ),
      ],
    );

    return _InfoCard(
      title: 'Informasi Properti',
      icon: Icons.apartment_rounded,
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                image,
                const SizedBox(height: 16),
                details,
                if (tx.shouldDisplayPaymentQr) ...[
                  const SizedBox(height: 16),
                  _PaymentQrPreview(url: tx.midtransQrUrl!),
                ],
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                image,
                const SizedBox(width: 20),
                Expanded(child: details),
                if (tx.shouldDisplayPaymentQr) ...[
                  const SizedBox(width: 16),
                  _PaymentQrPreview(url: tx.midtransQrUrl!),
                ],
              ],
            ),
    );
  }

  Widget _buildTransactionSummaryCard(PurchaseOrderModel tx) {
    final amount = _formatCurrency((tx.totalPrice ?? 0).toDouble());
    final date = tx.confirmedAt ?? tx.processedAt ?? tx.createdAt;

    return _InfoCard(
      title: 'Ringkasan Transaksi',
      icon: Icons.receipt_long_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final metrics = [
                _SummaryMetric(
                  icon: Icons.payments_outlined,
                  label: 'Total Pembayaran',
                  value: amount,
                  emphasized: true,
                ),
                _SummaryMetric(
                  icon: Icons.credit_card_outlined,
                  label: 'Metode Pembayaran',
                  value: tx.paymentMethod,
                ),
                _SummaryMetric(
                  icon: Icons.calendar_month_outlined,
                  label: 'Tanggal Transaksi',
                  value: _formatDate(date, withTime: true),
                ),
              ];
              if (constraints.maxWidth < 620) {
                return Column(
                  children: [
                    for (final metric in metrics)
                      _DetailRow(label: metric.label, value: metric.value),
                  ],
                );
              }
              return Row(
                children: [
                  for (var index = 0; index < metrics.length; index++) ...[
                    if (index > 0)
                      Container(
                        width: 1,
                        height: 52,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        color: _border,
                      ),
                    Expanded(child: metrics[index]),
                  ],
                ],
              );
            },
          ),
          const Divider(height: 24),
          _DetailRow(label: 'Nomor Invoice', value: _invoiceNumber),
        ],
      ),
    );
  }

  Widget _buildBuyerCard(PurchaseOrderModel tx) {
    final name = tx.buyerNameSnapshot.trim();
    return _InfoCard(
      title: 'Informasi Pembeli',
      icon: Icons.person_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFFF5E0C8),
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _brown,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name.isEmpty ? 'Nama tidak tersedia' : name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (tx.buyerPhoneSnapshot != null)
            _IconDetailRow(
              icon: Icons.phone_outlined,
              value: tx.buyerPhoneSnapshot!,
            ),
          if (tx.buyerEmail != null)
            _IconDetailRow(icon: Icons.email_outlined, value: tx.buyerEmail!),
          if (tx.buyerAddress != null)
            _IconDetailRow(
              icon: Icons.location_on_outlined,
              value: tx.buyerAddress!,
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(PurchaseOrderModel tx) {
    final statusColor = _statusColors[tx.status] ?? Colors.grey;
    return _InfoCard(
      title: 'Informasi Pembayaran',
      icon: tx.isQris ? Icons.qr_code_scanner_rounded : Icons.payments_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusBadge(
            label: tx.isConfirmed
                ? 'Pembayaran berhasil'
                : _statusLabels[tx.status] ?? tx.status,
            color: statusColor,
          ),
          const SizedBox(height: 14),
          _DetailRow(label: 'Metode Pembayaran', value: tx.paymentMethod),
          if (!tx.isQris && !tx.isCash && tx.bankName != null)
            _DetailRow(label: 'Bank Tujuan', value: tx.bankName!),
          if (!tx.isQris && !tx.isCash && tx.bankAccountNumber != null)
            _DetailRow(label: 'Nomor Rekening', value: tx.bankAccountNumber!),
          if (!tx.isQris && !tx.isCash && tx.bankAccountName != null)
            _DetailRow(label: 'Atas Nama', value: tx.bankAccountName!),
          if (tx.referenceNumber != null)
            _DetailRow(label: 'No. Referensi', value: tx.referenceNumber!),
          if (tx.isQris && tx.midtransTransactionId != null)
            _DetailRow(
              label: 'ID Transaksi Midtrans',
              value: tx.midtransTransactionId!,
            ),
        ],
      ),
    );
  }

  Widget _buildCashReceiptCard(BuildContext context, PurchaseOrderModel tx) {
    final proofUrl = tx.paymentProofUrl;
    return _InfoCard(
      title: 'Bukti Kwitansi',
      icon: Icons.receipt_long_rounded,
      child: proofUrl == null || proofUrl.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(Icons.image_not_supported, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada kwitansi',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: const Color(0xFFF5E0C8),
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _showProofFullScreen(
                      context,
                      proofUrl,
                      'Kwitansi Pembayaran',
                    ),
                    child: SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: Image.network(
                        proofUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Center(child: Text('Kwitansi gagal dimuat')),
                      ),
                    ),
                  ),
                ),
                if (tx.paymentProofFilename != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    tx.paymentProofFilename!,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
                if (tx.paymentProofUploadedAt != null)
                  Text(
                    _formatDate(tx.paymentProofUploadedAt, withTime: true),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _showProofFullScreen(
                    context,
                    proofUrl,
                    'Kwitansi Pembayaran',
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('Lihat Kwitansi'),
                ),
              ],
            ),
    );
  }

  Widget _buildHistoryCard(PurchaseOrderModel tx) {
    return _InfoCard(
      title: 'Riwayat Transaksi',
      icon: Icons.history_rounded,
      child: LayoutBuilder(
        builder: (context, constraints) =>
            _buildHistoryTimeline(tx, horizontal: constraints.maxWidth >= 700),
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final downloadButton = OutlinedButton.icon(
                onPressed: () => InvoicePdfService().shareInvoice(transaction),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Download PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _brown,
                  side: const BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
              final printButton = FilledButton.icon(
                onPressed: () => InvoicePdfService().printInvoice(transaction),
                icon: const Icon(Icons.print_rounded, size: 18),
                label: const Text('Cetak Invoice'),
                style: FilledButton.styleFrom(
                  backgroundColor: _brown,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );

              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    downloadButton,
                    const SizedBox(height: 10),
                    printButton,
                  ],
                );
              }
              return Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    downloadButton,
                    const SizedBox(width: 12),
                    printButton,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryTimeline(
    PurchaseOrderModel tx, {
    required bool horizontal,
  }) {
    final steps = <Map<String, String?>>[];

    if (tx.createdAt != null) {
      steps.add({
        'label': 'Pemesanan Dibuat',
        'time': _formatDate(tx.createdAt, withTime: true),
        'actor': tx.buyerNameSnapshot,
        'done': 'true',
      });
    }
    if (tx.paymentProofUploadedAt != null) {
      steps.add({
        'label': tx.isCash
            ? 'Kwitansi Pembayaran Diupload'
            : 'Bukti Pembayaran Diupload',
        'time': _formatDate(tx.paymentProofUploadedAt, withTime: true),
        'actor': tx.buyerNameSnapshot,
        'done': 'true',
      });
    }
    if (tx.reviewedAt != null) {
      steps.add({
        'label': 'Diverifikasi Staf',
        'time': _formatDate(tx.reviewedAt, withTime: true),
        'actor': tx.verifiedBy,
        'done': 'true',
      });
    }
    if (tx.confirmedAt != null) {
      steps.add({
        'label': 'Disetujui',
        'time': _formatDate(tx.confirmedAt, withTime: true),
        'actor': tx.verifiedBy,
        'done': 'true',
      });
    }
    if (tx.status == 'confirmed') {
      steps.add({
        'label': 'Properti Terjual',
        'time': _formatDate(tx.confirmedAt, withTime: true),
        'actor': tx.verifiedBy,
        'done': 'true',
      });
    }
    if (tx.status == 'rejected') {
      steps.add({
        'label': 'Ditolak',
        'time': _formatDate(tx.rejectedAt, withTime: true),
        'actor': tx.verifiedBy,
        'done': 'false',
        'isRejected': 'true',
      });
    }

    if (steps.isEmpty) {
      return const Text(
        'Tidak ada riwayat tersedia.',
        style: TextStyle(color: Colors.grey),
      );
    }

    Widget marker(Map<String, String?> step) {
      final rejected = step['isRejected'] == 'true';
      final done = step['done'] == 'true';
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: rejected
              ? Colors.red
              : done
              ? Colors.green
              : Colors.grey.shade300,
          shape: BoxShape.circle,
        ),
        child: Icon(
          rejected
              ? Icons.close_rounded
              : done
              ? Icons.check_rounded
              : Icons.radio_button_unchecked,
          color: Colors.white,
          size: 16,
        ),
      );
    }

    Widget details(Map<String, String?> step) {
      final rejected = step['isRejected'] == 'true';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step['label'] ?? '',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: rejected ? Colors.red : const Color(0xFF321B10),
            ),
          ),
          if (step['time']?.isNotEmpty == true)
            Text(
              step['time']!,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          if (step['actor']?.trim().isNotEmpty == true)
            Text(
              'Oleh ${step['actor']}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
        ],
      );
    }

    if (horizontal) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < steps.length; index++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == steps.length - 1 ? 0 : 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        marker(steps[index]),
                        if (index < steps.length - 1)
                          Expanded(
                            child: Container(
                              height: 2,
                              margin: const EdgeInsets.only(left: 8),
                              color: const Color(0xFFE2CDB7),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    details(steps[index]),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return Column(
      children: [
        for (var index = 0; index < steps.length; index++)
          Padding(
            padding: EdgeInsets.only(
              bottom: index == steps.length - 1 ? 0 : 10,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    marker(steps[index]),
                    if (index < steps.length - 1)
                      Container(
                        width: 2,
                        height: 32,
                        color: const Color(0xFFE2CDB7),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(child: details(steps[index])),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _PropertyMeta extends StatelessWidget {
  const _PropertyMeta({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 240),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: const Color(0xFF9A5A2A)),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: const Color(0xFF9A5A2A)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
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
            fontSize: emphasized ? 21 : 14,
            fontWeight: FontWeight.w900,
            color: Color(0xFF7A3B1E),
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _PaymentQrPreview extends StatelessWidget {
  const _PaymentQrPreview({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 158,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0E1D2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'QR PEMBAYARAN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Color(0xFF7A3B1E),
            ),
          ),
          const SizedBox(height: 8),
          Image.network(
            url,
            width: 126,
            height: 126,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(
              width: 126,
              height: 126,
              child: Center(
                child: Text(
                  'QRIS gagal dimuat',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final Widget child;
  final IconData? icon;

  const _InfoCard({required this.title, required this.child, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEFE6DD), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x084A1F09),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: const Color(0xFF8B3E0F)),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Color(0xFF5C1E04),
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF7F0EB)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _IconDetailRow extends StatelessWidget {
  final IconData icon;
  final String value;

  const _IconDetailRow({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: Colors.grey),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class InvoicePrintPage extends StatelessWidget {
  final PurchaseOrderModel transaction;
  const InvoicePrintPage({super.key, required this.transaction});

  static const _brown = Color(0xFF7A3B1E);
  static const _brownLight = Color(0xFFF5E0C8);
  static const _border = Color(0xFFE7CCAE);
  static const _bg = Color(0xFFFFF8F0);

  String get _invoiceNumber {
    try {
      final dt = DateTime.parse(transaction.createdAt ?? '').toLocal();
      final year = dt.year;
      final monthStr = dt.month.toString().padLeft(2, '0');
      final dayStr = dt.day.toString().padLeft(2, '0');
      final numStr = transaction.id.toString().padLeft(4, '0');
      return 'INV/$year/$monthStr$dayStr/$numStr';
    } catch (_) {
      return 'INV/${DateTime.now().year}/${transaction.id.toString().padLeft(4, '0')}';
    }
  }

  String _formatCurrency(double amount) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);

  String _formatDate(String? raw, {bool withTime = false}) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return withTime
          ? '${DateFormat('dd MMM yyyy', 'id_ID').format(dt)}, ${DateFormat('HH:mm').format(dt)} WIB'
          : DateFormat('dd MMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _brown,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Invoice',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              _invoiceNumber,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download PDF',
            onPressed: () => InvoicePdfService().shareInvoice(transaction),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: _brown,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.home_work_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'INVOICE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            _invoiceNumber,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _formatDate(tx.createdAt),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _InvoiceStatusBadge(status: tx.status),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Body ──
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Buyer + Payment
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _InvoiceSection(
                            title: 'Kepada',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.buyerNameSnapshot,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                if (tx.buyerPhoneSnapshot != null)
                                  _InvoiceInfoLine(
                                    icon: Icons.phone_rounded,
                                    text: tx.buyerPhoneSnapshot!,
                                  ),
                                if (tx.buyerAddress != null)
                                  _InvoiceInfoLine(
                                    icon: Icons.location_on_rounded,
                                    text: tx.buyerAddress!,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _InvoiceSection(
                            title: 'Pembayaran',
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _InvoiceKV('Metode', tx.paymentMethod),
                                if (tx.bankName != null)
                                  _InvoiceKV('Bank', tx.bankName!),
                                if (tx.bankAccountNumber != null)
                                  _InvoiceKV('No. Rek', tx.bankAccountNumber!),
                                if (tx.bankAccountName != null)
                                  _InvoiceKV('Atas Nama', tx.bankAccountName!),
                                if (tx.paymentDueAt != null)
                                  _InvoiceKV(
                                    'Jatuh Tempo',
                                    _formatDate(tx.paymentDueAt),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    const Divider(color: _border),
                    const SizedBox(height: 12),

                    // Property table
                    const Text(
                      'Rincian Properti',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _brown,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Table(
                      border: TableBorder.all(
                        color: _border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      columnWidths: const {
                        0: FlexColumnWidth(3),
                        1: FlexColumnWidth(1),
                        2: FlexColumnWidth(2),
                      },
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: _brownLight),
                          children: [
                            _th('Properti'),
                            _th('Qty'),
                            _th('Harga', right: true),
                          ],
                        ),
                        TableRow(
                          children: [
                            _td(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.propertyTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    tx.propertyLocation,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _td(
                              const Text('1', style: TextStyle(fontSize: 13)),
                            ),
                            _td(
                              Text(
                                _formatCurrency(tx.propertyPrice),
                                style: const TextStyle(fontSize: 13),
                              ),
                              right: true,
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _brownLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Total: ',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              _formatCurrency(tx.payableAmount),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: _brown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (tx.notes != null) ...[
                      const SizedBox(height: 16),
                      const Divider(color: _border),
                      const SizedBox(height: 8),
                      const Text(
                        'Catatan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: _brown,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(tx.notes!, style: const TextStyle(fontSize: 12)),
                    ],

                    if (tx.rejectionReason != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cancel_rounded,
                              color: Colors.red,
                              size: 15,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Alasan Penolakan: ${tx.rejectionReason}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Divider(color: _border),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _InvoiceKV(
                            'Dibuat',
                            _formatDate(tx.createdAt, withTime: true),
                          ),
                        ),
                        if (tx.confirmedAt != null)
                          Expanded(
                            child: _InvoiceKV(
                              'Dikonfirmasi',
                              _formatDate(tx.confirmedAt, withTime: true),
                            ),
                          ),
                        if (tx.verifiedBy != null)
                          Expanded(
                            child: _InvoiceKV(
                              'Diverifikasi Oleh',
                              tx.verifiedBy!,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Footer ──
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 20,
                ),
                decoration: const BoxDecoration(
                  color: _brownLight,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Text(
                    'Dokumen ini diterbitkan secara otomatis oleh sistem.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _th(String text, {bool right = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Text(
      text,
      textAlign: right ? TextAlign.right : TextAlign.left,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 12,
        color: _brown,
      ),
    ),
  );

  static Widget _td(Widget child, {bool right = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    child: right
        ? Align(alignment: Alignment.centerRight, child: child)
        : child,
  );
}

class _InvoiceStatusBadge extends StatelessWidget {
  final String status;
  const _InvoiceStatusBadge({required this.status});

  static const _labels = {
    'confirmed': 'Terjual',
    'pending_payment': 'Pending',
    'payment_uploaded': 'Dipesan',
    'payment_review': 'Dipesan',
    'rejected': 'Ditolak',
    'cancelled': 'Dibatalkan',
  };
  static const _colors = {
    'confirmed': Color(0xFF1B874B),
    'pending_payment': Color(0xFF1967D2),
    'payment_uploaded': Color(0xFFCB7D2A),
    'payment_review': Color(0xFFCB7D2A),
    'rejected': Color(0xFFC74C4C),
    'cancelled': Color(0xFF6C6C6C),
  };

  @override
  Widget build(BuildContext context) {
    final label = _labels[status] ?? status;
    final color = _colors[status] ?? Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _InvoiceSection extends StatelessWidget {
  final String title;
  final Widget child;
  const _InvoiceSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          color: Colors.grey,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class _InvoiceInfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InvoiceInfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 13, color: Colors.grey),
        const SizedBox(width: 4),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
      ],
    ),
  );
}

class _InvoiceKV extends StatelessWidget {
  final String label;
  final String value;
  const _InvoiceKV(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}
