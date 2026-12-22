import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class BottomNavSection extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int notificationCount;

  const BottomNavSection({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.notificationCount = 0,
  });

  @override
  State<BottomNavSection> createState() => _BottomNavSectionState();
}

class _BottomNavSectionState extends State<BottomNavSection> {
  // ── Nav tab definitions ──────────────────────────────────────────────────
  // Index mapping: 0=Beranda, 1=Jelajah, FAB(center), 4=Notifikasi, 3=Profil
  static const _navItems = [
    _NavItem(
      tabIndex: 0,
      unselected: Icons.home_outlined,
      selected: Icons.home_rounded,
      label: 'Beranda',
    ),
    _NavItem(
      tabIndex: 1,
      unselected: Icons.explore_outlined,
      selected: Icons.explore_rounded,
      label: 'Jelajah',
    ),
    _NavItem(
      tabIndex: 4,
      unselected: Icons.notifications_none_rounded,
      selected: Icons.notifications_rounded,
      label: 'Notifikasi',
    ),
    _NavItem(
      tabIndex: 3,
      unselected: Icons.person_outline_rounded,
      selected: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  // ── Bar sizing ───────────────────────────────────────────────────────────
  static const double _barHeight = 72.0;
  static const double _fabSize = 58.0;
  static const double _fabRingPad = 5.0;
  static const double _totalHeight = _barHeight;

  // ── State ────────────────────────────────────────────────────────────────
  final GlobalKey _fabKey = GlobalKey();
  bool _isMenuOpen = false;
  bool _isFabPressed = false;
  int? _bouncingTabIndex;
  OverlayEntry? _menuOverlay;

  // ── FAB menu ─────────────────────────────────────────────────────────────

  void _toggleFabMenu() => _isMenuOpen ? _closeFabMenu() : _openFabMenu();

  void _openFabMenu() {
    final box = _fabKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final fabCenter =
        box.localToGlobal(Offset.zero) +
        Offset(box.size.width / 2, box.size.height / 2);

    setState(() => _isMenuOpen = true);

    _menuOverlay = OverlayEntry(
      builder: (_) => _FabMenuOverlay(
        fabCenter: fabCenter,
        onDismiss: _closeFabMenu,
        onConsultation: () {
          _closeFabMenu();
          Navigator.pushNamed(context, '/consultation');
        },
        onSurvey: () {
          _closeFabMenu();
          Navigator.pushNamed(context, '/survey/new');
        },
      ),
    );
    Overlay.of(context).insert(_menuOverlay!);
  }

  void _closeFabMenu() {
    _menuOverlay?.remove();
    _menuOverlay = null;
    if (mounted) setState(() => _isMenuOpen = false);
  }

  @override
  void dispose() {
    _closeFabMenu();
    super.dispose();
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;

        // 5 slots: 2 left | FAB center | 2 right → equal spacing w/6 each
        //   slot centers: w/6, w/3, w/2, 2w/3, 5w/6
        final positions = [
          w / 6, // Beranda   16.7 %
          w / 3, // Jelajah   33.3 %
          // FAB:       w / 2       50.0 %
          w * 2 / 3, // Notifikasi 66.7 %
          w * 5 / 6, // Profil     83.3 %
        ];

        return SizedBox(
          height: _totalHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _barHeight,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 12,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Nav icons (4 items) ──
              for (int i = 0; i < _navItems.length; i++)
                _buildNavIcon(
                  cx: positions[i],
                  item: _navItems[i],
                  badgeCount: _navItems[i].tabIndex == 4
                      ? widget.notificationCount
                      : 0,
                ),

              // ── Floating FAB ──
              Positioned(
                left: w / 2 - _fabSize / 2,
                top: -10,
                child: _buildFab(),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Nav icon ─────────────────────────────────────────────────────────────

  Widget _buildNavIcon({
    required double cx,
    required _NavItem item,
    int badgeCount = 0,
  }) {
    const double W = 64.0;
    final isActive = widget.currentIndex == item.tabIndex;
    final icon = isActive ? item.selected : item.unselected;
    const active = Color(0xFF8D4E18);
    const inactive = Color(0xFFC8B195);

    return Positioned(
      left: cx - W / 2,
      bottom: 0,
      height: _barHeight,
      width: W,
      child: GestureDetector(
        onTap: () {
          setState(() => _bouncingTabIndex = item.tabIndex);
          Future<void>.delayed(const Duration(milliseconds: 420), () {
            if (mounted && _bouncingTabIndex == item.tabIndex) {
              setState(() => _bouncingTabIndex = null);
            }
          });
          widget.onTap(item.tabIndex);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, isActive ? -4 : 0, 0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: isActive ? 22 : 0,
                height: 3,
                margin: EdgeInsets.only(bottom: isActive ? 6 : 9),
                decoration: BoxDecoration(
                  color: active,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(
                    scale: _bouncingTabIndex == item.tabIndex ? 1.16 : 1,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        icon,
                        size: 26,
                        color: isActive ? active : inactive,
                        key: ValueKey(isActive),
                      ),
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -7,
                      top: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontSize: isActive ? 10 : 9.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isActive ? active : inactive,
                ),
                child: Text(item.label),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── FAB ──────────────────────────────────────────────────────────────────

  Widget _buildFab() {
    final double outerSize = _fabSize + _fabRingPad * 2;
    return GestureDetector(
      key: _fabKey,
      onTapDown: (_) => setState(() => _isFabPressed = true),
      onTapCancel: () => setState(() => _isFabPressed = false),
      onTapUp: (_) => setState(() => _isFabPressed = false),
      onTap: _toggleFabMenu,
      child: AnimatedScale(
        scale: _isFabPressed ? 0.92 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: outerSize,
          height: outerSize,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(_fabRingPad),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isMenuOpen
                    ? const Color(0xFF4A1A04)
                    : const Color(0xFF8D4E18),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, animation) =>
                    RotationTransition(turns: animation, child: child),
                child: Icon(
                  _isMenuOpen ? Icons.close_rounded : Icons.add_rounded,
                  key: ValueKey(_isMenuOpen),
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Fan Menu Overlay ────────────────────────────────────────────────────────

class _FabMenuOverlay extends StatefulWidget {
  final Offset fabCenter;
  final VoidCallback onDismiss;
  final VoidCallback onConsultation;
  final VoidCallback onSurvey;

  const _FabMenuOverlay({
    required this.fabCenter,
    required this.onDismiss,
    required this.onConsultation,
    required this.onSurvey,
  });

  @override
  State<_FabMenuOverlay> createState() => _FabMenuOverlayState();
}

class _FabMenuOverlayState extends State<_FabMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // Radius: bigger = icons float higher above FAB
  static const double _radius = 120.0;

  // 135° = upper-left  |  45° = upper-right  (from right-horizontal)
  static const double _leftAngle = 135.0 * math.pi / 180;
  static const double _rightAngle = 45.0 * math.pi / 180;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Dim barrier
        GestureDetector(
          onTap: widget.onDismiss,
          behavior: HitTestBehavior.opaque,
          child: Container(color: Colors.black.withValues(alpha: 0.30)),
        ),
        // Konsultasi (upper-left)
        _fanItem(
          angle: _leftAngle,
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Konsultasi',
          onTap: widget.onConsultation,
        ),
        // Survei (upper-right)
        _fanItem(
          angle: _rightAngle,
          icon: Icons.calendar_month_outlined,
          label: 'Survei',
          onTap: widget.onSurvey,
        ),
      ],
    );
  }

  Widget _fanItem({
    required double angle,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    const double itemR = 28.0;
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, _) {
        final t = _anim.value;
        final dx = math.cos(angle) * _radius * t;
        final dy = -math.sin(angle) * _radius * t;
        return Positioned(
          left: widget.fabCenter.dx + dx - itemR,
          top: widget.fabCenter.dy + dy - itemR,
          child: Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: t.clamp(0.0, 1.0),
              child: _ItemCircle(icon: icon, label: label, onTap: onTap),
            ),
          ),
        );
      },
    );
  }
}

// ─── Single menu icon circle ─────────────────────────────────────────────────

class _ItemCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ItemCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8D4E18).withValues(alpha: 0.22),
                  blurRadius: 14,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: const Color(0xFF8D4E18), size: 26),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6E340B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Nav Item Data ─────────────────────────────────────────────────────────────

class _NavItem {
  final int tabIndex;
  final IconData unselected;
  final IconData selected;
  final String label;
  const _NavItem({
    required this.tabIndex,
    required this.unselected,
    required this.selected,
    required this.label,
  });
}
