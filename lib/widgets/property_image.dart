import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Menampilkan gambar properti dari URL jaringan dengan header tunnel dan
/// fallback otomatis ke asset lokal `assets/images/<nama_file>` apabila
/// jaringan gagal/lambat, lalu ke [placeholder] jika tetap tidak tersedia.
class PropertyImage extends StatelessWidget {
  const PropertyImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;

  static String? localAssetPath(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.pathSegments.isEmpty) return null;

    final filename = Uri.decodeComponent(uri.pathSegments.last);
    if (filename.isEmpty ||
        filename == '.' ||
        filename == '..' ||
        filename.contains('/') ||
        filename.contains(r'\')) {
      return null;
    }

    return 'assets/images/$filename';
  }

  Widget _buildFallback() {
    return placeholder ??
        Container(
          width: width,
          height: height,
          color: const Color(0xFFF3DDC2),
          child: const Center(
            child: Icon(
              Icons.image_not_supported_rounded,
              color: Color(0xFF8E4E16),
            ),
          ),
        );
  }

  Widget _buildAssetFallback(String? assetPath) {
    if (assetPath == null) return _buildFallback();
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _buildFallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    final assetPath = localAssetPath(trimmed);

    if (trimmed.isEmpty) {
      return _buildAssetFallback(assetPath);
    }

    return Image.network(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      headers: kIsWeb ? null : const {'bypass-tunnel-reminder': '1'},
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return _buildFallback();
      },
      errorBuilder: (_, _, _) => _buildAssetFallback(assetPath),
    );
  }
}
