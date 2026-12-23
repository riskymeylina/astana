// ════════════════════════════════════════════════════════════════════════════
// MANAGE CONSULTATIONS PAGE  (Staff)
// Uses the same ConsultationService / ConsultationRequestModel as the
// buyer-side and main staff consultation module. No dummy data.
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../models/consultation_request_model.dart';
import '../../services/consultation_service.dart';
import '../../widgets/braga_page_header.dart';
import 'consultation_detail_page.dart';

class ManageConsultationsPage extends StatefulWidget {
  const ManageConsultationsPage({super.key});

  @override
  State<ManageConsultationsPage> createState() =>
      _ManageConsultationsPageState();
}

class _ManageConsultationsPageState extends State<ManageConsultationsPage> {
  final ConsultationService _consultationService = ConsultationService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  bool _isLocaleReady = false;
  String _selectedTab = 'all';
  String _searchQuery = '';
  String? _errorMessage;
  List<ConsultationRequestModel> _consultations = const [];

  // ── colours ───────────────────────────────────────────────────────────────
  static const _brown = Color(0xFF632B0A);
  static const _brownMid = Color(0xFF964B1A);
  static const _textDark = Color(0xFF2F2318);
  static const _textMid = Color(0xFF5A4535);
  static const _textLight = Color(0xFF8A7563);
  static const _border = Color(0xFFF0E1CF);
  static const _bg = Color(0xFFFDFBF9);

  // ── lifecycle ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _preparePage();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _preparePage() async {
    await initializeDateFormatting('id_ID');
    if (!mounted) return;

    _searchController.addListener(() {
      if (!mounted) return;
      setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      );
    });

    setState(() => _isLocaleReady = true);
    await _loadConsultations();
  }

  Future<void> _loadConsultations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _consultationService.getStaffConsultationRequests();
    if (!mounted) return;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      setState(() {
        _consultations = _consultationService.parseConsultations(response.body);
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _errorMessage = _consultationService.parseMessage(response.body);
      _isLoading = false;
    });
  }

  // Open the chat with the selected conversation, without a detail lookup.
  void _openChatRoom(ConsultationRequestModel consultation) {
    if (!mounted) return;
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ConsultationDetailPage(
              consultationId: consultation.id,
              initialConsultation: consultation,
              openChatRoom: true,
            ),
          ),
        )
        .then((_) {
          if (mounted) _loadConsultations();
        });
  }

  // ── status tabs + search ──────────────────────────────────────────────────
  List<ConsultationRequestModel> get _visible {
    final filtered = _consultations.where((c) {
      if (c.hasAdministrativeNotePreview ||
          c.shouldHideEmptyCustomerServiceRoom) {
        return false;
      }

      final matchesTab = switch (_selectedTab) {
        'unread' => c.unreadCount > 0,
        'resolved' => c.status == 'resolved',
        _ => true,
      };
      if (!matchesTab) return false;
      if (_searchQuery.isEmpty) return true;

      final searchable = [
        c.buyerName,
        c.buyerPhone,
        c.buyerEmail,
        c.propertyTitle ?? '',
        c.propertyLocation ?? '',
        c.topic,
        c.message,
        c.lastMessage ?? '',
      ].join(' ').toLowerCase();
      return searchable.contains(_searchQuery);
    }).toList();

    filtered.sort((a, b) => _sortDate(b).compareTo(_sortDate(a)));

    final Map<int, ConsultationRequestModel> grouped = {};
    for (final c in filtered) {
      if (!grouped.containsKey(c.buyerUserId)) {
        grouped[c.buyerUserId] = c;
      } else {
        final existing = grouped[c.buyerUserId]!;
        grouped[c.buyerUserId] = ConsultationRequestModel(
          id: existing.id,
          buyerUserId: existing.buyerUserId,
          buyerName: existing.buyerName,
          buyerPhone: existing.buyerPhone,
          buyerEmail: existing.buyerEmail,
          buyerWhatsapp: existing.buyerWhatsapp,
          propertyId: existing.propertyId,
          propertyTitle: existing.propertyTitle,
          propertyLocation: existing.propertyLocation,
          topic: existing.topic,
          preferredContactMethod: existing.preferredContactMethod,
          message: existing.message,
          status: existing.status,
          staffNotes: existing.staffNotes,
          processedByUserId: existing.processedByUserId,
          processedByName: existing.processedByName,
          processedAt: existing.processedAt,
          createdAt: existing.createdAt,
          updatedAt: existing.updatedAt,
          lastMessage: existing.lastMessage,
          lastMessageAt: existing.lastMessageAt ?? existing.createdAt,
          lastMessageSenderUserId: existing.lastMessageSenderUserId,
          lastMessageReadAt: existing.lastMessageReadAt,
          unreadCount: existing.unreadCount + c.unreadCount,
          surveyId: existing.surveyId,
          surveyStatus: existing.surveyStatus,
          surveyDate: existing.surveyDate,
          surveyTime: existing.surveyTime,
        );
      }
    }

    return grouped.values.toList();
  }

  DateTime _sortDate(ConsultationRequestModel c) =>
      DateTime.tryParse(
        c.lastMessageAt ?? c.updatedAt ?? c.createdAt ?? '',
      )?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);

  // ── time helper ───────────────────────────────────────────────────────────
  String _fullDate(String? value) {
    final parsed = DateTime.tryParse(value ?? '')?.toLocal();
    if (parsed == null) return 'Tanggal tidak tersedia';
    return DateFormat('d MMMM yyyy', 'id_ID').format(parsed);
  }

  String _fullTime(String? value) {
    final parsed = DateTime.tryParse(value ?? '')?.toLocal();
    if (parsed == null) return '--.-- WIB';
    return '${DateFormat('HH.mm', 'id_ID').format(parsed)} WIB';
  }

  int get _unreadCount => _consultations.where((c) => c.unreadCount > 0).length;

  // ════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BragaPageHeader(
            title: 'Chat Konsultasi Konsumen',
            subtitle: 'Kelola semua percakapan konsultasi dengan konsumen Anda',
            decorativeIcon: Icons.forum_rounded,
            showBackButton: !kIsWeb,
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: _buildSearchBar(),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _buildStatusTabs(),
          ),

          Expanded(
            child: RefreshIndicator(
              color: _brown,
              onRefresh: _loadConsultations,
              child: _buildBody(),
            ),
          ),

          _buildBottomBar(),
        ],
      ),
    );
  }

  // ── Search Bar ────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 13, color: _textDark),
        decoration: InputDecoration(
          hintText: 'Cari nama, properti, topik, atau pesan…',
          hintStyle: const TextStyle(color: Color(0xFFB0A090), fontSize: 13),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _textLight,
            size: 18,
          ),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  onPressed: _searchController.clear,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: _textLight,
                    size: 18,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  // ── Status tabs ───────────────────────────────────────────────────────────
  Widget _buildStatusTabs() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          _chip(value: 'all', label: 'Semua'),
          _chip(
            value: 'unread',
            label: 'Belum dibaca',
            badgeCount: _unreadCount > 0 ? _unreadCount : null,
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String value,
    required String label,
    int? badgeCount,
  }) {
    final isSelected = _selectedTab == value;
    return InkWell(
      onTap: () => setState(() => _selectedTab = value),
      borderRadius: BorderRadius.circular(100),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? _brown : Colors.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isSelected ? Colors.transparent : const Color(0xFFFAF0E6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : _textMid,
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Color(0xFFE28A43),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Bottom Bar ────────────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    final visible = _visible.length;
    final total = _consultations.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: _bg,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Menampilkan $visible dari $total percakapan',
            style: const TextStyle(fontSize: 12, color: _textLight),
          ),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _loadConsultations,
            style: ElevatedButton.styleFrom(
              backgroundColor: _brown,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 14),
            label: const Text(
              'Muat ulang',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    if (!_isLocaleReady || _isLoading) {
      return const Center(child: CircularProgressIndicator(color: _brownMid));
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          _InfoCard(
            icon: Icons.error_outline_rounded,
            iconColor: const Color(0xFFC74C4C),
            title: 'Gagal memuat chat konsultasi',
            message: _errorMessage!,
            actionLabel: 'Coba lagi',
            onPressed: _loadConsultations,
          ),
        ],
      );
    }

    final list = _visible;
    if (list.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [
          _InfoCard(
            icon: Icons.forum_rounded,
            iconColor: _brownMid,
            title: 'Chat tidak ditemukan',
            message:
                'Tidak ada pengajuan konsultasi dari konsumen saat ini. '
                'Coba ubah kata kunci pencarian.',
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final c = list[index];
        return _ConsultationTile(
          consultation: c,
          formatDate: _fullDate,
          formatTime: _fullTime,
          onOpenRoom: () => _openChatRoom(c),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// CONSULTATION TILE
// ════════════════════════════════════════════════════════════════════════════
class _ConsultationTile extends StatefulWidget {
  final ConsultationRequestModel consultation;
  final String Function(String?) formatDate;
  final String Function(String?) formatTime;
  final VoidCallback onOpenRoom;

  const _ConsultationTile({
    required this.consultation,
    required this.formatDate,
    required this.formatTime,
    required this.onOpenRoom,
  });

  @override
  State<_ConsultationTile> createState() => _ConsultationTileState();
}

class _ConsultationTileState extends State<_ConsultationTile> {
  static const _avatarColors = [
    Color(0xFFE28A43),
    Color(0xFF7C5CBF),
    Color(0xFF3B82F6),
    Color(0xFF3DAA6E),
    Color(0xFFCB4D4D),
    Color(0xFF0891B2),
  ];

  bool _isHovered = false;
  bool _isPressed = false;

  Color get _avatarColor =>
      _avatarColors[widget.consultation.buyerUserId % _avatarColors.length];

  @override
  Widget build(BuildContext context) {
    final consultation = widget.consultation;
    final formatDate = widget.formatDate;
    final formatTime = widget.formatTime;
    final name = consultation.buyerName.trim().isEmpty
        ? 'Konsumen'
        : consultation.buyerName.trim();
    final preview = consultation.lastMessage?.trim() ?? '';
    final hasUnread = consultation.unreadCount > 0;
    final lastTime =
        consultation.lastMessageAt ??
        consultation.updatedAt ??
        consultation.createdAt;
    final statusStyle = switch (consultation.status) {
      'resolved' => (
        'Selesai',
        const Color(0xFF687D34),
        const Color(0xFFF0F4E3),
      ),
      'rejected' => (
        'Ditolak',
        const Color(0xFFB34336),
        const Color(0xFFFFE9E5),
      ),
      _ => null,
    };

    final isRaised = _isHovered || _isPressed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _isPressed ? 1 : (_isHovered ? -3 : 0),
        0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isRaised
              ? const Color(0xFFB57C3A)
              : (hasUnread ? const Color(0xFFF0D2B7) : const Color(0xFFF0E1CF)),
          width: isRaised ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isRaised
                ? const Color(0x33964B1A)
                : (hasUnread
                      ? const Color(0x1A964B1A)
                      : const Color(0x0A3D2415)),
            blurRadius: isRaised ? 22 : (hasUnread ? 16 : 12),
            offset: Offset(0, isRaised ? 10 : 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onOpenRoom,
          onHover: (hovered) {
            if (_isHovered != hovered) {
              setState(() => _isHovered = hovered);
            }
          },
          onHighlightChanged: (pressed) {
            if (_isPressed != pressed) {
              setState(() => _isPressed = pressed);
            }
          },
          mouseCursor: SystemMouseCursors.click,
          hoverColor: const Color(0x08B57C3A),
          splashColor: const Color(0x1AB57C3A),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Avatar ───────────────────────────────────────────────
                CircleAvatar(
                  radius: 22,
                  backgroundColor: _avatarColor,
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // ── Name + topic + preview ────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2F2318),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        preview.isEmpty ? 'Belum ada pesan.' : preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: hasUnread
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: hasUnread
                              ? const Color(0xFF4A3020)
                              : const Color(0xFF756354),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Container(width: 1, height: 46, color: const Color(0xFFEADCCF)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 160,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: Color(0xFFB57C3A),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              formatDate(lastTime),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF8A7563),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 21, top: 5),
                        child: Text(
                          formatTime(lastTime),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4A3020),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (statusStyle != null) ...[
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusStyle.$3,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: statusStyle.$2,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          statusStyle.$1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusStyle.$2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// INFO CARD (error / empty state)
// ════════════════════════════════════════════════════════════════════════════
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onPressed;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E1CF)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: iconColor),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2F2318),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF8A7563),
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onPressed != null) ...[
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF632B0A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
