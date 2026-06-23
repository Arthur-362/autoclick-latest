import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Сервис загрузки фото товаров в Supabase Storage (bucket: product-images).
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  final _client = Supabase.instance.client;
  final _picker = ImagePicker();

  /// Открывает галерею, загружает выбранное фото в Supabase Storage
  /// и возвращает публичный URL. Возвращает null если пользователь отменил.
  Future<String?> pickAndUpload() async {
    // 1. Открываем галерею
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,   // немного сжимаем — меньше трафика
      maxWidth: 1200,
    );
    if (picked == null) return null;

    // 2. Уникальное имя файла: timestamp + оригинальное расширение
    final rawExt = picked.path.split('.').last.toLowerCase();
    // Android иногда даёт jpg вместо jpeg — нормализуем
    final ext = rawExt == 'jpg' ? 'jpeg' : rawExt;
    final fileName = 'product_${DateTime.now().millisecondsSinceEpoch}.$ext';

    // 3. Загружаем в bucket product-images
    final bytes = await File(picked.path).readAsBytes();
    await _client.storage.from('product-images').uploadBinary(
      fileName,
      bytes,
      fileOptions: FileOptions(
        contentType: 'image/$ext',
        upsert: false,
      ),
    );

    // 4. Получаем публичный URL
    final url = _client.storage
        .from('product-images')
        .getPublicUrl(fileName);

    return url;
  }
}
