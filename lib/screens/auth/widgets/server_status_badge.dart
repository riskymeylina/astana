import 'package:material_ui/material_ui.dart';

import '../../../services/app_config.dart';

const _brown = Color(0xFF6F3212);
const _textGrey = Color(0xFF7A7A7A);

/// Badge ringkas untuk memantau status koneksi backend dan mengatur ulang
/// server otomatis (LAN/Emulator/USB) atau URL tunnel tanpa perlu rebuild app.
class ServerStatusBadge extends StatefulWidget {
  const ServerStatusBadge({super.key});

  @override
  State<ServerStatusBadge> createState() => _ServerStatusBadgeState();
}

class _ServerStatusBadgeState extends State<ServerStatusBadge> {
  bool _isChecking = false;

  Future<void> _openServerDialog() async {
    final urlController = TextEditingController(text: AppConfig.serverBaseUrl);
    bool dialogBusy = false;
    String? feedback;
    bool feedbackSuccess = AppConfig.isConnected;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> handleAutoDetect() async {
              setDialogState(() {
                dialogBusy = true;
                feedback = 'Mencari server di jaringan lokal & emulator...';
              });
              final ok = await AppConfig.resetToAutoDetect();
              if (!context.mounted) return;
              urlController.text = AppConfig.serverBaseUrl;
              setDialogState(() {
                dialogBusy = false;
                feedbackSuccess = ok;
                feedback = ok
                    ? 'Terhubung ke ${AppConfig.serverBaseUrl}'
                    : 'Server belum ditemukan otomatis. Pastikan backend berjalan atau isi URL server.';
              });
              if (mounted) setState(() {});
            }

            Future<void> handleSaveManual() async {
              final raw = urlController.text.trim();
              if (raw.isEmpty) return;
              setDialogState(() {
                dialogBusy = true;
                feedback = 'Menguji koneksi ke $raw...';
              });
              final ok = await AppConfig.setCustomServerUrl(raw);
              if (!context.mounted) return;
              setDialogState(() {
                dialogBusy = false;
                feedbackSuccess = ok;
                feedback = ok
                    ? 'Berhasil terhubung ke ${AppConfig.serverBaseUrl}'
                    : 'URL disimpan, namun server belum merespons.';
              });
              if (mounted) setState(() {});
            }

            return AlertDialog(
              title: const Text(
                'Koneksi Server Backend',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Emulator & HP satu Wi-Fi/USB dideteksi otomatis. Jika demo beda jaringan internet, tempel URL tunnel di bawah:',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlController,
                    enabled: !dialogBusy,
                    decoration: InputDecoration(
                      labelText: 'URL Server',
                      hintText: 'https://contoh.trycloudflare.com',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (feedback != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      feedback!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: feedbackSuccess
                            ? Colors.green.shade700
                            : Colors.orange.shade800,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: dialogBusy ? null : handleAutoDetect,
                  child: const Text(
                    'Scan Otomatis',
                    style: TextStyle(color: _brown),
                  ),
                ),
                ElevatedButton(
                  onPressed: dialogBusy ? null : handleSaveManual,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brown,
                    foregroundColor: Colors.white,
                  ),
                  child: dialogBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan & Uji'),
                ),
              ],
            );
          },
        );
      },
    );

    urlController.dispose();
    if (mounted) setState(() {});
  }

  Future<void> _quickRefresh() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    await AppConfig.redetect(force: !AppConfig.isConnected);
    if (mounted) {
      setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected = AppConfig.isConnected;
    final dotColor = connected ? Colors.green.shade600 : Colors.orange.shade700;
    final label = connected
        ? 'Server terhubung'
        : 'Server belum terhubung (ketuk untuk atur)';

    return Center(
      child: InkWell(
        onTap: _openServerDialog,
        onLongPress: _quickRefresh,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isChecking)
                const SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.8),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 11.5, color: _textGrey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.tune_rounded, size: 13, color: _textGrey),
            ],
          ),
        ),
      ),
    );
  }
}
