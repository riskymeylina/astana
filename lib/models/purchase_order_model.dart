class PurchaseOrderModel {
  final int id;
  final int? buyerUserId;
  final int? buyerRecordId;
  final int propertyId;
  final String propertyTitle;
  final String propertyLocation;
  final String? propertyThumbnailUrl;
  final double propertyPrice;
  final String paymentMethod;
  final String? paymentAccountNumber;
  final String? paymentAccountName;
  final String? paymentBankNote;
  final double paymentAmount;
  final String? paymentDueAt;
  final String? cancelledAt;
  final String buyerNameSnapshot;
  final String? buyerEmail;
  final String? buyerPhoneSnapshot;
  final String? buyerAddressSnapshot;
  final String? notes;
  final String status;
  final String? paymentProofUrl;
  final String? paymentProofUploadedAt;
  final int? processedByUserId;
  final String? processedByName;
  final String? rejectionReason;
  final String? processedAt;
  final String? midtransOrderId;
  final String? midtransTransactionId;
  final String? midtransQrUrl;
  final String? midtransEnvironment;
  final String? midtransPaymentStatus;
  final String? midtransExpiryTime;
  final double? midtransGrossAmount;
  final double? midtransOriginalGrossAmount;
  final bool isSandboxNominalSimulation;
  final bool isSandboxSimulationAvailable;
  final bool isSandboxSimulated;
  final String? createdAt;
  final String? updatedAt;

  const PurchaseOrderModel({
    required this.id,
    this.buyerUserId,
    this.buyerRecordId,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyLocation,
    required this.propertyThumbnailUrl,
    required this.propertyPrice,
    required this.paymentMethod,
    required this.paymentAccountNumber,
    required this.paymentAccountName,
    required this.paymentBankNote,
    required this.paymentAmount,
    required this.paymentDueAt,
    required this.cancelledAt,
    required this.buyerNameSnapshot,
    this.buyerEmail,
    required this.buyerPhoneSnapshot,
    required this.buyerAddressSnapshot,
    required this.notes,
    required this.status,
    required this.paymentProofUrl,
    required this.paymentProofUploadedAt,
    required this.processedByUserId,
    required this.processedByName,
    required this.rejectionReason,
    required this.processedAt,
    this.midtransOrderId,
    this.midtransTransactionId,
    this.midtransQrUrl,
    this.midtransEnvironment,
    this.midtransPaymentStatus,
    this.midtransExpiryTime,
    this.midtransGrossAmount,
    this.midtransOriginalGrossAmount,
    this.isSandboxNominalSimulation = false,
    this.isSandboxSimulationAvailable = false,
    this.isSandboxSimulated = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    final id = _toInt(json['id'] ?? json['id_purchase']);
    final propertyId = _toInt(json['propertyId'] ?? json['property_id']);

    if (id == null || propertyId == null) {
      throw const FormatException('Data pemesanan tidak valid');
    }

    return PurchaseOrderModel(
      id: id,
      buyerUserId: _toInt(json['buyerUserId'] ?? json['buyer_user_id']),
      buyerRecordId: _toInt(json['buyerRecordId'] ?? json['buyer_record_id']),
      propertyId: propertyId,
      propertyTitle: _toText(json['propertyTitle']),
      propertyLocation: _toText(json['propertyLocation']),
      propertyThumbnailUrl: _toOptionalText(json['propertyThumbnailUrl']),
      propertyPrice: _toDouble(json['propertyPrice']),
      paymentMethod: _toText(json['paymentMethod']),
      paymentAccountNumber: _toOptionalText(json['paymentAccountNumber']),
      paymentAccountName: _toOptionalText(json['paymentAccountName']),
      paymentBankNote: _toOptionalText(json['paymentBankNote']),
      paymentAmount: _toDouble(json['paymentAmount']),
      paymentDueAt: _toOptionalText(json['paymentDueAt']),
      cancelledAt: _toOptionalText(json['cancelledAt']),
      buyerNameSnapshot: _toText(json['buyerNameSnapshot']),
      buyerEmail: _toOptionalText(json['buyerEmail'] ?? json['buyer_email']),
      buyerPhoneSnapshot: _toOptionalText(json['buyerPhoneSnapshot']),
      buyerAddressSnapshot: _toOptionalText(json['buyerAddressSnapshot']),
      notes: _toOptionalText(json['notes']),
      status: _toText(json['status']),
      paymentProofUrl: _toOptionalText(json['paymentProofUrl']),
      paymentProofUploadedAt: _toOptionalText(json['paymentProofUploadedAt']),
      processedByUserId: _toInt(json['processedByUserId']),
      processedByName: _toOptionalText(json['processedByName']),
      rejectionReason: _toOptionalText(json['rejectionReason']),
      processedAt: _toOptionalText(json['processedAt']),
      midtransOrderId: _toOptionalText(
        json['midtransOrderId'] ?? json['midtrans_order_id'],
      ),
      midtransTransactionId: _toOptionalText(
        json['midtransTransactionId'] ?? json['midtrans_transaction_id'],
      ),
      midtransQrUrl: _toOptionalText(
        json['midtransQrUrl'] ?? json['midtrans_qr_url'],
      ),
      midtransEnvironment: _toOptionalText(
        json['midtransEnvironment'] ?? json['midtrans_environment'],
      ),
      midtransPaymentStatus: _toOptionalText(
        json['midtransPaymentStatus'] ?? json['midtrans_payment_status'],
      ),
      midtransExpiryTime: _toOptionalText(
        json['midtransExpiryTime'] ?? json['midtrans_expiry_time'],
      ),
      midtransGrossAmount:
          json['midtransGrossAmount'] == null &&
              json['midtrans_gross_amount'] == null
          ? null
          : _toDouble(
              json['midtransGrossAmount'] ?? json['midtrans_gross_amount'],
            ),
      midtransOriginalGrossAmount:
          json['midtransOriginalGrossAmount'] == null &&
              json['midtrans_original_gross_amount'] == null
          ? null
          : _toDouble(
              json['midtransOriginalGrossAmount'] ??
                  json['midtrans_original_gross_amount'],
            ),
      isSandboxNominalSimulation:
          json['isSandboxNominalSimulation'] == true ||
          json['is_sandbox_nominal_simulation'] == true,
      isSandboxSimulationAvailable:
          json['isSandboxSimulationAvailable'] == true ||
          json['is_sandbox_simulation_available'] == true,
      isSandboxSimulated:
          json['isSandboxSimulated'] == true ||
          json['is_sandbox_simulated'] == true,
      createdAt: _toOptionalText(json['createdAt']),
      updatedAt: _toOptionalText(json['updatedAt']),
    );
  }

  // Getter alias untuk TransactionsPage & SalesReportPage
  String? get buyerName =>
      buyerNameSnapshot.isNotEmpty ? buyerNameSnapshot : null;
  String? get invoiceNumber => 'INV-$id';
  double? get totalPrice => paymentAmount > 0 ? paymentAmount : propertyPrice;

  // Modifikasi & Penambahan Alias Baru Agar Sinkron dengan Halaman Detail & Sales Report
  String? get propertyType => null;
  String? get propertyImageUrl => propertyThumbnailUrl;
  String? get propertyLandArea => null;
  String? get propertyBuildingArea => null;
  String? get buyerAddress => buyerAddressSnapshot;
  String? get bankName => paymentBankNote;
  String? get bankAccountNumber => paymentAccountNumber;
  String? get bankAccountName => paymentAccountName;
  String? get referenceNumber => null;
  String? get paymentProofFilename => paymentProofUrl != null
      ? (isCash ? 'kwitansi_$id.png' : 'bukti_transfer_$id.png')
      : null;
  String? get confirmedAt => reportStatus == 'confirmed' ? processedAt : null;
  String? get reviewedAt => processedAt;
  String? get rejectedAt => status == 'rejected' ? processedAt : null;
  String? get verifiedBy => processedByName;

  String get reportStatus =>
      isUnverifiedLegacySettlement ? 'payment_review' : status;
  bool get isPendingPayment => status == 'pending_payment';
  bool get isPaymentUploaded => status == 'payment_uploaded';
  bool get isPaymentReview => reportStatus == 'payment_review';
  bool get isConfirmed => reportStatus == 'confirmed';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';
  bool get isQris => paymentMethod.toUpperCase().contains('QRIS');
  bool get isCash =>
      paymentMethod.toLowerCase().contains('cash') ||
      paymentMethod.toLowerCase().contains('tunai');
  String? get normalizedMidtransEnvironment =>
      midtransEnvironment?.trim().toLowerCase();
  bool get isSandboxTransaction =>
      isSandboxSimulated ||
      normalizedMidtransEnvironment == 'sandbox' ||
      midtransPaymentStatus?.toLowerCase().startsWith('sandbox_') == true;
  bool get hasUnknownMidtransEnvironment =>
      isQris &&
      normalizedMidtransEnvironment != 'production' &&
      normalizedMidtransEnvironment != 'sandbox';
  bool get isUnverifiedLegacySettlement =>
      hasUnknownMidtransEnvironment &&
      processedByUserId == null &&
      const {
        'settlement',
        'capture',
      }.contains(midtransPaymentStatus?.toLowerCase());
  bool get isQrisSettled =>
      !isSandboxTransaction &&
      normalizedMidtransEnvironment == 'production' &&
      midtransPaymentStatus?.toLowerCase() == 'settlement';
  String get midtransDisplayStatus {
    if (isConfirmed && processedByUserId != null) {
      return 'Dikonfirmasi Staf';
    }
    if (isSandboxTransaction) return 'Simulasi Sandbox';
    if (isConfirmed) {
      return midtransPaymentStatus?.toLowerCase().startsWith('sandbox_') == true
          ? 'Dikonfirmasi Staf'
          : 'Lunas';
    }
    if (midtransPaymentStatus == 'amount_mismatch') {
      return 'Nominal tidak sesuai';
    }
    if (midtransPaymentStatus?.startsWith('sandbox_') == true) {
      return 'Sandbox (gunakan simulasi)';
    }
    if (midtransPaymentStatus?.toLowerCase() == 'settlement' ||
        midtransPaymentStatus?.toLowerCase() == 'capture') {
      return 'Menunggu Konfirmasi Staf';
    }
    return midtransPaymentStatus ?? 'Menunggu Pembayaran';
  }

  bool get hasSandboxQrisAmountDifference =>
      isQris &&
      midtransGrossAmount != null &&
      midtransGrossAmount! < payableAmount;
  bool get isSandboxQrDemo =>
      isSandboxSimulationAvailable ||
      isSandboxTransaction ||
      midtransPaymentStatus?.startsWith('sandbox_') == true;
  bool get shouldDisplayPaymentQr =>
      isQris && isPendingPayment && (midtransQrUrl ?? '').trim().isNotEmpty;
  bool get canUploadProof => (isPendingPayment || isRejected) && isCash;
  bool get isActive => !isConfirmed && !isRejected && !isCancelled;
  double get payableAmount => paymentAmount > 0 ? paymentAmount : propertyPrice;

  static int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      final normalized = value.trim();
      if (normalized.isEmpty) {
        return null;
      }
      return int.tryParse(normalized);
    }

    return null;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

  static String _toText(dynamic value) => value?.toString() ?? '';

  static String? _toOptionalText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }
    return text;
  }
}
