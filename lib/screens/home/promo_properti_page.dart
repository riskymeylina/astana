import 'package:material_ui/material_ui.dart';

import '../../models/property_model.dart';
import '../../services/property_service.dart';
import '../../widgets/property_image.dart';

const _bgWarm = Color(0xFFF6ECE0);
const _surfaceCream = Color(0xFFFFFBF6);
const _brownDark = Color(0xFF2F2318);
const _brownBrand = Color(0xFF6F3212);
const _brownMid = Color(0xFF8E4E16);
const _goldAccent = Color(0xFFF2A927);
const _borderSoft = Color(0xFFE8D8C4);
const _textMuted = Color(0xFF7A6653);

class PromoPropertiPage extends StatefulWidget {
  const PromoPropertiPage({super.key});

  @override
  State<PromoPropertiPage> createState() => _PromoPropertiPageState();
}

class _PromoPropertiPageState extends State<PromoPropertiPage> {
  final PropertyService _propertyService = PropertyService();
  final PageController _heroPageController = PageController();

  bool _isLoading = true;
  String? _errorMessage;
  List<PropertyModel> _properties = const [];
  int _selectedHeroImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProperties();
  }

  @override
  void dispose() {
    _heroPageController.dispose();
    super.dispose();
  }

  Future<void> _loadProperties() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _propertyService.getProperties();
    if (!mounted) return;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      setState(() {
        _errorMessage = _propertyService.parseMessage(response.body);
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _properties = _propertyService.parseProperties(response.body);
      _selectedHeroImageIndex = 0;
      _isLoading = false;
    });
  }

  List<PropertyModel> get _orderedProperties => _properties;

  PropertyModel? get _heroProperty {
    if (_orderedProperties.isEmpty) return null;
    // Prioritaskan properti yang statusnya Tersedia sebagai sorotan utama jika ada
    for (final p in _orderedProperties) {
      if (p.status == 'available') return p;
    }
    return _orderedProperties.first;
  }

  List<PropertyModel> get _otherProperties {
    final hero = _heroProperty;
    if (hero == null) return const [];
    return _orderedProperties.where((p) => p.id != hero.id).toList();
  }

  void _handleBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  void _openPropertyDetail(PropertyModel property) {
    Navigator.pushNamed(context, '/property-detail', arguments: property.id);
  }

  void _selectHeroImage(int index) {
    setState(() => _selectedHeroImageIndex = index);
    if (_heroPageController.hasClients) {
      _heroPageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final heroProperty = _heroProperty;
    final otherProperties = _otherProperties;

    return Scaffold(
      backgroundColor: _bgWarm,
      body: Column(
        children: [
          _PromoTopBar(
            totalCount: _orderedProperties.length,
            onBack: _handleBack,
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _brownMid),
                  )
                : _errorMessage != null
                ? _PromoStateMessage(
                    message: _errorMessage!,
                    onPressed: _loadProperties,
                  )
                : heroProperty == null
                ? _PromoStateMessage(
                    message: 'Belum ada properti promo tersedia',
                    onPressed: _loadProperties,
                  )
                : RefreshIndicator(
                    onRefresh: _loadProperties,
                    color: _brownMid,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          _PromoHeroSection(
                            property: heroProperty,
                            pageController: _heroPageController,
                            currentIndex: _selectedHeroImageIndex,
                            onPageChanged: (index) {
                              setState(() => _selectedHeroImageIndex = index);
                            },
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              color: _surfaceCream,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28),
                              ),
                            ),
                            child: SafeArea(
                              top: false,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  22,
                                  18,
                                  28,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _PromoTitleBlock(
                                      property: heroProperty,
                                      propertyService: _propertyService,
                                      onOpenDetail: () =>
                                          _openPropertyDetail(heroProperty),
                                    ),
                                    const SizedBox(height: 24),
                                    const _PromoSectionHeader(
                                      title: 'Fasilitas Unggulan',
                                      subtitle: 'Kelengkapan unit dan kawasan',
                                    ),
                                    const SizedBox(height: 12),
                                    _PromoFacilityRow(property: heroProperty),
                                    const SizedBox(height: 20),
                                    const _PromoBannerCard(),
                                    const SizedBox(height: 24),
                                    const _PromoSectionHeader(
                                      title: 'Galeri Properti',
                                      subtitle:
                                          'Ketuk foto untuk pratinjau di atas',
                                    ),
                                    const SizedBox(height: 12),
                                    _PromoGalleryRow(
                                      property: heroProperty,
                                      selectedIndex: _selectedHeroImageIndex,
                                      onSelectImage: _selectHeroImage,
                                    ),
                                    const SizedBox(height: 26),
                                    const _PromoSectionHeader(
                                      title: 'Promo Lainnya',
                                      subtitle:
                                          'Pilihan unit menarik di katalog kami',
                                    ),
                                    const SizedBox(height: 12),
                                    if (otherProperties.isEmpty)
                                      _PromoEmptyGallery(
                                        onRetry: _loadProperties,
                                      )
                                    else
                                      GridView.builder(
                                        itemCount: otherProperties.length,
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              mainAxisSpacing: 12,
                                              crossAxisSpacing: 12,
                                              childAspectRatio: 0.76,
                                            ),
                                        itemBuilder: (context, index) {
                                          final property =
                                              otherProperties[index];
                                          return _PromoGalleryCard(
                                            property: property,
                                            propertyService: _propertyService,
                                            onTap: () =>
                                                _openPropertyDetail(property),
                                          );
                                        },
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
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TOP BAR (tombol panah kembali + judul + jumlah promo)
// ─────────────────────────────────────────────────────────────────────────────
class _PromoTopBar extends StatelessWidget {
  const _PromoTopBar({required this.totalCount, required this.onBack});

  final int totalCount;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            _RoundIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Kembali',
              onTap: onBack,
              backgroundColor: Colors.white,
              iconColor: _brownDark,
              size: 42,
              borderColor: _borderSoft,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Promo Properti',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _brownDark,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Penawaran terbaik hari ini',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (totalCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _borderSoft),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_offer_rounded,
                      size: 14,
                      color: _brownMid,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$totalCount Unit',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _brownMid,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HERO SECTION (kartu foto swipeable dengan indikator & tombol panah slide)
// ─────────────────────────────────────────────────────────────────────────────
class _PromoHeroSection extends StatelessWidget {
  const _PromoHeroSection({
    required this.property,
    required this.pageController,
    required this.currentIndex,
    required this.onPageChanged,
  });

  final PropertyModel property;
  final PageController pageController;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;

  List<String> get _images {
    final list = property.gallery
        .where((g) => g.imageUrl.trim().isNotEmpty)
        .map((g) => g.imageUrl)
        .toList();
    return list.isEmpty ? const [''] : list;
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final heroHeight = (MediaQuery.of(context).size.height * 0.36)
        .clamp(250.0, 340.0)
        .toDouble();
    final safeIndex = currentIndex.clamp(0, images.length - 1);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: heroHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: pageController,
                itemCount: images.length,
                onPageChanged: onPageChanged,
                itemBuilder: (context, index) {
                  return PropertyImage(
                    imageUrl: images[index],
                    fit: BoxFit.cover,
                    placeholder: Container(
                      color: const Color(0xFFF0DCC0),
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          color: _brownMid,
                          size: 42,
                        ),
                      ),
                    ),
                  );
                },
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.45, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.22),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: _InfoPill(
                        label: property.category.toUpperCase(),
                        filled: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 15,
                            color: Color(0xFFE05D1B),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Promo Saat Ini',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _brownMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (images.length > 1) ...[
                Positioned(
                  left: 10,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _RoundIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Foto sebelumnya',
                      onTap: () {
                        final prev = safeIndex > 0
                            ? safeIndex - 1
                            : images.length - 1;
                        pageController.animateToPage(
                          prev,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      backgroundColor: Colors.black.withValues(alpha: 0.36),
                      iconColor: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _RoundIconButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Foto berikutnya',
                      onTap: () {
                        final next = safeIndex < images.length - 1
                            ? safeIndex + 1
                            : 0;
                        pageController.animateToPage(
                          next,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      backgroundColor: Colors.black.withValues(alpha: 0.36),
                      iconColor: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
              ],
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        shadows: [Shadow(color: Colors.black45, blurRadius: 8)],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (images.length > 1)
                          Row(
                            children: List.generate(
                              images.length > 6 ? 6 : images.length,
                              (index) {
                                final isActive =
                                    index ==
                                    (safeIndex %
                                        (images.length > 6
                                            ? 6
                                            : images.length));
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(right: 5),
                                  width: isActive ? 20 : 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                );
                              },
                            ),
                          ),
                        const Spacer(),
                        if (images.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${safeIndex + 1}/${images.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TITLE BLOCK (ringkasan harga, alamat utuh, kartu info sejajar, & tombol CTA)
// ─────────────────────────────────────────────────────────────────────────────
class _PromoTitleBlock extends StatelessWidget {
  const _PromoTitleBlock({
    required this.property,
    required this.propertyService,
    required this.onOpenDetail,
  });

  final PropertyModel property;
  final PropertyService propertyService;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final isAvailable = property.status == 'available';
    final statusColor = isAvailable
        ? const Color(0xFF1F9D6B)
        : property.status == 'booking'
        ? const Color(0xFFD9821E)
        : const Color(0xFFC94A4A);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu harga & lokasi
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderSoft),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Harga Promo Spesial',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          propertyService.formatPrice(property.price),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _brownBrand,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      property.statusLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (property.location.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: Color(0xFFF2E6D8)),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6E7D5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: _brownMid,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        property.location,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF574332),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Kartu info sejajar dengan tinggi sama rata
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickFeatureCard(
                  icon: Icons.apartment_rounded,
                  title: 'Klaster / Kategori',
                  value: property.category,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickFeatureCard(
                  icon: Icons.verified_rounded,
                  title: 'Ketersediaan',
                  value: property.statusLabel,
                  valueColor: statusColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onOpenDetail,
            style: ElevatedButton.styleFrom(
              backgroundColor: _brownBrand,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Lihat Detail Properti',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FASILITAS ROW
// ─────────────────────────────────────────────────────────────────────────────
class _PromoFacilityRow extends StatelessWidget {
  const _PromoFacilityRow({required this.property});

  final PropertyModel property;

  @override
  Widget build(BuildContext context) {
    final facilities = <_FacilityItem>[
      const _FacilityItem(icon: Icons.directions_car_rounded, label: 'Carport'),
      const _FacilityItem(icon: Icons.security_rounded, label: 'Keamanan 24J'),
      const _FacilityItem(icon: Icons.park_rounded, label: 'Taman Asri'),
      const _FacilityItem(icon: Icons.water_drop_rounded, label: 'Air Bersih'),
      const _FacilityItem(icon: Icons.bolt_rounded, label: 'Listrik Siap'),
      _FacilityItem(icon: Icons.home_work_rounded, label: property.category),
    ];

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: facilities.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = facilities[index];
          return _FacilityTile(icon: item.icon, label: item.label);
        },
      ),
    );
  }
}

class _FacilityItem {
  const _FacilityItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _FacilityTile extends StatelessWidget {
  const _FacilityTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBD2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _brownMid, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF574332),
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PROMO BANNER CARD
// ─────────────────────────────────────────────────────────────────────────────
class _PromoBannerCard extends StatelessWidget {
  const _PromoBannerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4E2), Color(0xFFFFE8C8)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF2C97A), width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _brownBrand,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.percent_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Penawaran Terbatas Bulan Ini',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: _brownDark,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Booking unit pilihan sekarang untuk mengamankan harga terbaik.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B5744),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _goldAccent),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: _brownMid,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Berakhir dalam 12 hari',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _brownMid,
                          ),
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
}

// ─────────────────────────────────────────────────────────────────────────────
// GALLERY ROW (thumbnail interaktif yang mengubah preview di hero)
// ─────────────────────────────────────────────────────────────────────────────
class _PromoGalleryRow extends StatelessWidget {
  const _PromoGalleryRow({
    required this.property,
    required this.selectedIndex,
    required this.onSelectImage,
  });

  final PropertyModel property;
  final int selectedIndex;
  final ValueChanged<int> onSelectImage;

  @override
  Widget build(BuildContext context) {
    final images = property.gallery
        .where((g) => g.imageUrl.trim().isNotEmpty)
        .map((g) => g.imageUrl)
        .toList();

    if (images.isEmpty) {
      images.add('');
    }

    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isSelected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onSelectImage(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 112,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? _brownBrand : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: PropertyImage(
                  imageUrl: images[index],
                  width: 112,
                  height: 88,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    color: const Color(0xFFF3DDC2),
                    child: const Icon(
                      Icons.image_not_supported_rounded,
                      color: _brownMid,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION HEADER
// ─────────────────────────────────────────────────────────────────────────────
class _PromoSectionHeader extends StatelessWidget {
  const _PromoSectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: _brownDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12.5,
            color: _textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GALLERY GRID CARD ("Promo Lainnya" 2 kolom)
// ─────────────────────────────────────────────────────────────────────────────
class _PromoGalleryCard extends StatelessWidget {
  const _PromoGalleryCard({
    required this.property,
    required this.propertyService,
    required this.onTap,
  });

  final PropertyModel property;
  final PropertyService propertyService;
  final VoidCallback onTap;

  String get _displayImageUrl {
    if (property.gallery.isNotEmpty &&
        property.gallery.first.imageUrl.isNotEmpty) {
      return property.gallery.first.imageUrl;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = property.status == 'available';
    final statusBg = isAvailable
        ? const Color(0xFFE7F7F0)
        : const Color(0xFFF7EAE2);
    final statusFg = isAvailable
        ? const Color(0xFF1F9D6B)
        : const Color(0xFF8E4E16);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: _borderSoft),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PropertyImage(
                      imageUrl: _displayImageUrl,
                      fit: BoxFit.cover,
                      placeholder: Container(
                        color: const Color(0xFFF3DDC2),
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported_rounded,
                            color: _brownMid,
                          ),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.38),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          property.statusLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: statusFg,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _brownDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      property.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            propertyService.formatPrice(property.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _brownBrand,
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6E7D5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: _brownMid,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ─────────────────────────────────────────────────────────────────────────────
class _QuickFeatureCard extends StatelessWidget {
  const _QuickFeatureCard({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF6E7D5),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: _brownMid, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: valueColor ?? _brownDark,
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: filled
            ? Colors.black.withValues(alpha: 0.38)
            : const Color(0xFFF4E3CC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: filled
              ? Colors.white.withValues(alpha: 0.35)
              : const Color(0xFFE0C6A5),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: filled ? Colors.white : _brownMid,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
    required this.size,
    this.borderColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final Color? borderColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: backgroundColor,
      shape: CircleBorder(
        side: borderColor != null
            ? BorderSide(color: borderColor!)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: iconColor, size: size * 0.48),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY / ERROR STATES
// ─────────────────────────────────────────────────────────────────────────────
class _PromoEmptyGallery extends StatelessWidget {
  const _PromoEmptyGallery({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8EFE4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSoft),
      ),
      child: Column(
        children: [
          const Icon(Icons.photo_library_outlined, color: _brownMid, size: 30),
          const SizedBox(height: 8),
          const Text(
            'Belum ada promo lain untuk ditampilkan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF6B5744),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Muat ulang')),
        ],
      ),
    );
  }
}

class _PromoStateMessage extends StatelessWidget {
  const _PromoStateMessage({required this.message, required this.onPressed});

  final String message;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.home_work_rounded, size: 48, color: _brownMid),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF574332),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: _brownMid,
                foregroundColor: Colors.white,
              ),
              child: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
    );
  }
}
