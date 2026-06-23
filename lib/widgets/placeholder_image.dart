import 'package:flutter/material.dart';

/// Изображение товара с graceful fallback.
///
/// Если [imageUrl] не задан или не загрузился (битая ссылка/нет интернета),
/// вместо поломанной вёрстки показываем аккуратную графическую заглушку
/// с текстом «Фото недоступно» — как требует ТЗ.
class PlaceholderImage extends StatelessWidget {
  final String? imageUrl;
  final double borderRadius;

  const PlaceholderImage({super.key, this.imageUrl, this.borderRadius = 16});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: 1.3,
        child: (imageUrl == null || imageUrl!.isEmpty)
            ? const _Stub()
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const _Loading();
                },
                errorBuilder: (context, error, stackTrace) => const _Stub(),
              ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEFEFF2),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
    );
  }
}

class _Stub extends StatelessWidget {
  const _Stub();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEFEFF2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_not_supported_outlined, color: Colors.grey.shade400, size: 32),
          const SizedBox(height: 6),
          Text(
            'Фото недоступно',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
