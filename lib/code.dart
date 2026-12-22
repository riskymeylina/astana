import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'models/admin_models.dart';

class StaffManagementPage extends StatelessWidget {
  const StaffManagementPage({super.key, required this.staff, required this.onAdd, required this.onEdit, required this.onDelete});
  final List<AdminUserModel> staff;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit, onDelete;
  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    return Scaffold(appBar: AppBar(title: const Text('Manajemen Staf'), actions: [IconButton(onPressed: onAdd, icon: const Icon(Icons.person_add))]), body: Column(children: [
      Card(child: ListTile(title: const Text('Jumlah Staf'), trailing: Text('${staff.length}'))),
      Expanded(child: ListView.builder(
        itemCount: staff.length,
        itemBuilder: (context, index) {
          final user = staff[index];
          final joined = DateTime.tryParse(user.createdAt ?? '');
          return Card(child: ListTile(
            leading: CircleAvatar(child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase())),
            title: Text(user.name),
            subtitle: Text('${user.email} • ${user.phone ?? "-"}\n${user.role} • ${user.isActive ? "Aktif" : "Nonaktif"} • ${joined == null ? "-" : dateFormat.format(joined)}'),
            trailing: PopupMenuButton<String>(
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Ubah')),
                PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
              onSelected: (action) => action == 'edit' ? onEdit(user.id) : onDelete(user.id),
            ),
          ));
        },)),
    ]),
    );
  }
}