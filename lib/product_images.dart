// صور المنتجات القابلة للتغيير من داخل التطبيق — دعم صور متعددة لكل صنف.
// تُختار يدوياً من المعرض وتُحفظ محلياً (getApplicationDocumentsDirectory)
// لتعمل offline. الفهرس product_images.json يدعم الصيغتين: نص واحد (قديم)
// أو قائمة مسارات (جديد — سلايدات الوصفات).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ProductImageStore extends ChangeNotifier {
  ProductImageStore._();
  static final ProductImageStore instance = ProductImageStore._();

  // مفتاح ← قائمة مسارات (صور متعددة).
  final Map<String, List<String>> _paths = {};
  // مفتاح ← قائمة بايتات محمّلة.
  final Map<String, List<Uint8List>> _bytes = {};
  bool _loaded = false;

  // المفاتيح — تعتمد على معرّف الصنف.
  static String heroKey = 'hero';
  static String recipeKey(String id) => 'recipe_$id';
  static String packageKey(String id) => 'package_$id';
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
        // يدعم الصيغتين: نص واحد (أثر قديم) أو قائمة مسارات (صور متعددة).
        final v = e.value;
        final List<String> plist;
        if (v is String) {
          plist = [v];
        } else if (v is List) {
          plist = v.map((x) => x.toString()).toList();
        } else {
          plist = <String>[];
        }
        final valid = <String>[];
        final loaded = <Uint8List>[];
        for (final p in plist) {
          final file = File(p);
          if (await file.exists()) {
            valid.add(p);
            loaded.add(await file.readAsBytes());
          }
        }
        if (valid.isNotEmpty) {
          _paths[e.key] = valid;
          _bytes[e.key] = loaded;
        }
      }
    } catch (_) {
      // Offline / test environment: keep in-memory only.
    }
  }

  /// كل صور المفتاح [key] (للسلايدات).
  List<Uint8List> imagesFor(String key) => _bytes[key] ?? const [];

  bool hasImages(String key) => (_bytes[key]?.isNotEmpty) ?? false;

  /// أول صورة فقط (للتوافق مع الواجهات القديمة التي تعرض صورة واحدة).
  Uint8List? bytesFor(String key) {
    final l = _bytes[key];
    return (l == null || l.isEmpty) ? null : l.first;
  }

  bool hasCustom(String key) => (_bytes[key]?.isNotEmpty) ?? false;

  /// اختيار صور متعددة من المعرض وإضافتها إلى [key] (سلايدات الوصفات).
  Future<bool> pickMultiAndSave(String key) async {
    try {
      final picked = await ImagePicker().pickMultiImage(
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked.isEmpty) return false;
      final dir = await _imagesDir();
      final paths = _paths.putIfAbsent(key, () => <String>[]);
      final bytes = _bytes.putIfAbsent(key, () => <Uint8List>[]);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      for (var i = 0; i < picked.length; i++) {
        final b = await picked[i].readAsBytes();
        final ext = picked[i].path.split('.').last.toLowerCase();
        final safeExt =
            (ext == 'png' || ext == 'jpg' || ext == 'jpeg') ? ext : 'jpg';
        // اسم فريد: مفتاح + طابع زمني + فهرس — لتفادي التصادم.
        final fname = '${key}_$stamp`_$i.$safeExt';
        final file = File('${dir.path}/$fname');
        await file.writeAsBytes(b);
        paths.add(file.path);
        bytes.add(b);
      }
      await _persistIndex();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// اختيار صورة واحدة واستبدال كل صور [key] — للتوافق مع الواجهات القديمة.
  Future<bool> pickAndSave(String key) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (picked == null) return false;
      final bytes = await picked.readAsBytes();
      final dir = await _imagesDir();
      final ext = picked.path.split('.').last.toLowerCase();
      final safeExt =
          (ext == 'png' || ext == 'jpg' || ext == 'jpeg') ? ext : 'jpg';
      final file = File('${dir.path}/$key.$safeExt');
      await file.writeAsBytes(bytes);
      _bytes[key] = [bytes];
      _paths[key] = [file.path];
      await _persistIndex();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// حذف الصورة عند الفهرس [index] من المفتاح [key] ومن القرص.
  Future<bool> removeImageAt(String key, int index) async {
    try {
      final paths = _paths[key];
      final bytes = _bytes[key];
      if (paths == null || bytes == null) return false;
      if (index < 0 || index >= paths.length || index >= bytes.length) {
        return false;
      }
      final path = paths.removeAt(index);
      bytes.removeAt(index);
      if (paths.isEmpty || bytes.isEmpty) {
        _paths.remove(key);
        _bytes.remove(key);
      }
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
      await _persistIndex();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistIndex() async {
    try {
      // صورة واحدة ← نص (توافق قديم)؛ أكثر ← قائمة.
      final out = <String, dynamic>{};
      for (final e in _paths.entries) {
        out[e.key] = e.value.length == 1 ? e.value.first : e.value;
      }
      await (await _indexFile()).writeAsString(jsonEncode(out));
    } catch (_) {}
  }

  /// Widget يعرض أول صورة لـ [key]، أو [fallback] عند غيابها.
  Widget imageFor(
    String key,
    Widget fallback, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    final b = bytesFor(key);
    if (b != null) {
      return Image.memory(
        b,
        width: width,
        height: height,
        fit: fit,
        // فك ترميز أصغر عند العرض بمقاس محدود — أقل ذاكرة وأقل تهنيجاً
        // أثناء التمرير على شاشة 120Hz.
        cacheWidth:
            width != null && width.isFinite ? (width * 3).round() : null,
        gaplessPlayback: true,
      );
    }
    return fallback;
  }
}