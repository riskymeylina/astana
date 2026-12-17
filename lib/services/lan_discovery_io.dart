import 'dart:async';
import 'dart:io';

bool _isScannablePrivateIpv4(String ip) {
  // Abaikan subnet internal emulator Android (10.0.2.x sudah dicek via 10.0.2.2)
  if (ip.startsWith('10.0.2.')) return false;
  if (ip.startsWith('192.168.') || ip.startsWith('10.')) return true;

  final parts = ip.split('.');
  if (parts.length == 4 && parts[0] == '172') {
    final second = int.tryParse(parts[1]) ?? -1;
    return second >= 16 && second <= 31;
  }
  return false;
}

Future<bool> _probeTcpPort(String ip, int port, Duration timeout) async {
  Socket? socket;
  try {
    socket = await Socket.connect(ip, port, timeout: timeout);
    return true;
  } catch (_) {
    return false;
  } finally {
    socket?.destroy();
  }
}

Future<String?> discoverLanServerUrl({
  required int port,
  required Future<bool> Function(String url) verifyHealth,
}) async {
  List<NetworkInterface> interfaces;
  try {
    interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
  } catch (_) {
    return null;
  }

  final seenPrefixes = <String>{};
  final targetIps = <String>[];

  for (final iface in interfaces) {
    final lowerName = iface.name.toLowerCase();
    // Abaikan interface virtual/VPN yang jarang menjadi Wi-Fi LAN utama
    if (lowerName.contains('tun') || lowerName.contains('ppp')) {
      continue;
    }

    for (final addr in iface.addresses) {
      final ip = addr.address;
      if (!_isScannablePrivateIpv4(ip)) continue;

      final parts = ip.split('.');
      if (parts.length != 4) continue;
      final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      if (!seenPrefixes.add(prefix)) continue;

      // Utamakan alamat umum gateway/router/host lebih dulu, lalu sisanya
      final prioritySuffixes = <int>[1, 2, 10, 50, 100, 101, 102];
      final added = <int>{};
      final selfHost = int.tryParse(parts[3]);
      if (selfHost != null) added.add(selfHost);

      for (final suffix in prioritySuffixes) {
        if (added.add(suffix)) {
          targetIps.add('$prefix.$suffix');
        }
      }
      for (int i = 1; i <= 254; i++) {
        if (added.add(i)) {
          targetIps.add('$prefix.$i');
        }
      }
    }
  }

  if (targetIps.isEmpty) return null;

  const batchSize = 64;
  const tcpTimeout = Duration(milliseconds: 350);

  for (int offset = 0; offset < targetIps.length; offset += batchSize) {
    final end = (offset + batchSize).clamp(0, targetIps.length);
    final batch = targetIps.sublist(offset, end);

    final openIps = <String>[];
    await Future.wait(
      batch.map((ip) async {
        final isOpen = await _probeTcpPort(ip, port, tcpTimeout);
        if (isOpen) {
          openIps.add(ip);
        }
      }),
    );

    if (openIps.isNotEmpty) {
      for (final ip in openIps) {
        final candidateUrl = 'http://$ip:$port';
        if (await verifyHealth(candidateUrl)) {
          return candidateUrl;
        }
      }
    }
  }

  return null;
}
