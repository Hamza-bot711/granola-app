// صور المنتجات القابلة للتغيير من داخل التطبيق.
// يختار حمزة صورة من معرض الجوال (image_picker)، تُنسخ إلى مجلد
// مستندات التطبيق وتُحفظ خريطة المفتاح ← المسار في ملف JSON محلي،
// فتبقى الصورة بعد إغلاق التطبيق، وتعمل دون إنترنت.
// لاحقاً: نفس المفاتيح (hero / recipe_<id>) تُرفع إلى Appwrite للمزامنة.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ProductImageStore extends ChangeNotifier {
  ProductImageStore._();
  static final ProductImageStore instance = ProductImageStore._();

  final Map<String, String> _paths = {};
  final Map<String, Uint8List> _bytes = {};
  bool _loaded = false;

  static String heroKey = 'hero';
  static String recipeKey(String id) => 'recipe_$id';

  /// مفتاح صورة عبوة — كل الأصناف (وصفة وعبوة) تُدار يدوياً من المعرض
  /// (اعتماد حمزة 2026-12-27: توسيع آلية الصور لتغطي كل صنف).
  static String packageKey(String id) => 'package_$id';

  /// مفتاح صورة عميل.
  static String customerKey(String id) => 'customer_$id';

  Future<File> _indexFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/product_images.json');
  }

  Future<Directory> _imagesDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final d = Directory('${dir.path}/product_images');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final f = await _indexFile();
      if (!await f.exists()) return;
      final map = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      for (final e in map.entries) {
        final p = e.value as String;
        final file = File(p);
        if (await file.exists()) {
          _paths[e.key] = p;
          _bytes[e.key] = await file.readAsBytes();
        }
      }
    } catch (_) {
      // Offline / test environment: keep in-memory only.
    }
  }

  Uint8List? bytesFor(String key) => _bytes[key];

  bool hasCustom(String key) => _bytes.containsKey(key);

  /// Pick from the phone gallery and save under [key]. Returns false if
  /// the user cancelled or saving failed.
  Future<bool> pickAndSave(String key) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked == null) return false;
      final bytes = await picked.readAsBytes();
      _bytes[key] = bytes;
      try {
        final dir = await _imagesDir();
        final ext = picked.path.split('.').last.toLowerCase();
        final safeExt = (ext == 'png' || ext == 'jpg' || ext == 'jpeg')
            ? ext
            : 'jpg';
        final file = File('${dir.path}/$key.$safeExt');
        await file.writeAsBytes(bytes);
        _paths[key] = file.path;
        await (await _indexFile()).writeAsString(jsonEncode(_paths));
      } catch (_) {
        // Storage unavailable (e.g. web/test): image stays in memory.
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Widget showing the custom image for [key], or [fallback] if none.
  Widget imageFor(
    String key,
    Widget fallback, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    final b = _bytes[key];
    if (b != null) {
      return Image.memory(
        b,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
      );
    }
    return fallback;
  }
}
