import 'package:material_ui/material_ui.dart';

import '../../../services/auth_service.dart';
import '../../../widgets/braga_page_header.dart';
import 'buyer_profile_controller.dart';
import 'buyer_profile_header.dart';
import 'buyer_profile_menu.dart';
import 'buyer_profile_logout_tile.dart';

class BuyerProfilePage extends StatefulWidget {
  const BuyerProfilePage({super.key});

  @override
  State<BuyerProfilePage> createState() => _BuyerProfilePageState();
}

class _BuyerProfilePageState extends State<BuyerProfilePage> {
  final controller = BuyerProfileController();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const BragaPageHeader(
          title: 'Profil Saya',
          subtitle: 'Kelola akun dan aktivitas pembelian Anda.',
          decorativeIcon: Icons.person_rounded,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BuyerProfileHeader(
                  controller: controller,
                  onUploadSuccess: () => setState(() {}),
                ),
                const SizedBox(height: 16),
                BuyerProfileMenu(section: controller.sections[0]),
                const SizedBox(height: 14),
                BuyerProfileMenu(section: controller.sections[1]),
                const SizedBox(height: 16),
                BuyerProfileLogoutTile(
                  item: BuyerProfileController.logoutItem,
                  onTap: () => _handleLogout(context),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _handleLogout(BuildContext context) async {
    await AuthService().clearSession();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }
}
