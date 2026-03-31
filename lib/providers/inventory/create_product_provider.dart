import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/services/supabase_storage_service.dart';

// ── Image entry model ─────────────────────────────────────────────────────────

class ImageEntry {
  final String localPath;
  bool isUploading;
  String? url;
  String? error;

  ImageEntry({
    required this.localPath,
    this.isUploading = false,
    this.url,
    this.error,
  });
}

// ── Provider ──────────────────────────────────────────────────────────────────

class CreateProductProvider extends ChangeNotifier {
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> locations = [];
  List<Map<String, dynamic>> storages = [];
  List<Map<String, dynamic>> units = [];
  List<Map<String, dynamic>> suppliers = [];

  bool isLoadingLookups = true;
  bool isSaving = false;
  String? saveError;

  // ── Image state ─────────────────────────────────────────────────────────────
  static const int maxImages = 6;

  /// URLs already stored on the server (populated when editing).
  List<String> existingImageUrls = [];

  /// Newly-picked local files (pending / uploaded).
  final List<ImageEntry> images = [];

  int get totalImageCount => existingImageUrls.length + images.length;
  bool get canAddMore => totalImageCount < maxImages;

  bool get hasUploadingImages => images.any((e) => e.isUploading);

  /// Final URL list sent to the API = kept server images + newly uploaded ones.
  List<String> get allImageUrls => [
        ...existingImageUrls,
        ...images.where((e) => e.url != null).map((e) => e.url!),
      ];

  /// Pre-load existing images when opening the edit screen.
  void initForEdit(Product product) {
    existingImageUrls = List<String>.from(product.imageUrls);
    images.clear();
    notifyListeners();
  }

  /// Reset image state for a fresh create form.
  void resetImages() {
    existingImageUrls = [];
    images.clear();
    notifyListeners();
  }

  void removeExistingImage(int index) {
    if (index >= 0 && index < existingImageUrls.length) {
      existingImageUrls.removeAt(index);
      notifyListeners();
    }
  }

  Future<void> addImages(ImageSource source) async {
    if (!canAddMore) return;

    final picker = ImagePicker();
    List<XFile> files = [];

    if (source == ImageSource.gallery) {
      final picked = await picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      files = picked.take(maxImages - totalImageCount).toList();
    } else {
      final file = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (file != null) files = [file];
    }

    if (files.isEmpty) return;

    final entries = files
        .map((f) => ImageEntry(localPath: f.path, isUploading: true))
        .toList();
    images.addAll(entries);
    notifyListeners();

    await Future.wait(entries.map(_uploadEntry));
  }

  Future<void> _uploadEntry(ImageEntry entry) async {
    try {
      final bytes =
          Uint8List.fromList(await File(entry.localPath).readAsBytes());
      final ext = entry.localPath.split('.').last.toLowerCase();
      final safeExt = ext == 'png' ? 'png' : 'jpg';
      final url =
          await SupabaseStorageService.uploadProductImage(bytes, safeExt);
      entry.url = url;
      if (url == null) entry.error = 'Upload failed';
    } catch (e) {
      entry.error = e.toString();
      debugPrint('[PRODUCT] image upload error: $e');
    }
    entry.isUploading = false;
    notifyListeners();
  }

  void removeNewImage(int index) {
    if (index >= 0 && index < images.length) {
      images.removeAt(index);
      notifyListeners();
    }
  }

  // ── Lookups ─────────────────────────────────────────────────────────────────

  Future<void> loadLookups(Map<String, String> headers) async {
    isLoadingLookups = true;
    notifyListeners();

    final h = {...headers, 'Accept': 'application/json'};

    try {
      final results = await Future.wait([
        _fetchList('${AppConfig.apiBase}/categories', h),
        _fetchList('${AppConfig.apiBase}/user/locations', h),
        _fetchList('${AppConfig.apiBase}/storages', h),
        _fetchList('${AppConfig.apiBase}/units', h),
        _fetchList('${AppConfig.apiBase}/suppliers', h),
      ]);
      categories = results[0];
      locations = results[1];
      storages = results[2];
      units = results[3];
      suppliers = results[4];
    } catch (e) {
      debugPrint('[PRODUCT] loadLookups error: $e');
    }

    isLoadingLookups = false;
    notifyListeners();
  }

  // ── Create (POST) ────────────────────────────────────────────────────────────

  Future<bool> save(
    Map<String, String> headers,
    Map<String, dynamic> data,
  ) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    final payload = {
      ...data,
      if (allImageUrls.isNotEmpty) 'image_urls': allImageUrls,
    };

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBase}/products'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );

      debugPrint('[PRODUCT] POST ${response.statusCode}: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        resetImages();
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = e.toString();
      debugPrint('[PRODUCT] save error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Update (PUT) ─────────────────────────────────────────────────────────────

  Future<bool> update(
    int productId,
    Map<String, String> headers,
    Map<String, dynamic> data,
  ) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    final payload = {
      ...data,
      'image_urls': allImageUrls,
    };

    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBase}/products/$productId'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );

      debugPrint('[PRODUCT] PUT ${response.statusCode}: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        resetImages();
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = e.toString();
      debugPrint('[PRODUCT] update error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Add lookup entries ───────────────────────────────────────────────────────

  /// Generic POST to a lookup endpoint. Returns the created item on success.
  Future<Map<String, dynamic>?> _createLookup(
    String url,
    Map<String, String> headers,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = jsonDecode(response.body);
        if (json is Map<String, dynamic>) {
          return (json['data'] as Map<String, dynamic>?) ?? json;
        }
      }
      debugPrint('[PRODUCT] createLookup ${response.statusCode}: ${response.body}');
    } catch (e) {
      debugPrint('[PRODUCT] createLookup error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> addCategory(
      Map<String, String> headers, String name) async {
    final item = await _createLookup(
        '${AppConfig.apiBase}/categories', headers, {'name': name});
    if (item != null) {
      categories.add(item);
      notifyListeners();
    }
    return item;
  }

  Future<Map<String, dynamic>?> addStorage(
      Map<String, String> headers, String name) async {
    final item = await _createLookup(
        '${AppConfig.apiBase}/storages', headers, {'name': name});
    if (item != null) {
      storages.add(item);
      notifyListeners();
    }
    return item;
  }

  Future<Map<String, dynamic>?> addUnit(
      Map<String, String> headers, String name, String shortName) async {
    final item = await _createLookup('${AppConfig.apiBase}/units', headers, {
      'name': name,
      if (shortName.isNotEmpty) 'short_name': shortName,
    });
    if (item != null) {
      units.add(item);
      notifyListeners();
    }
    return item;
  }

  Future<Map<String, dynamic>?> addLocation(
      Map<String, String> headers, String locationName) async {
    final item = await _createLookup(
        '${AppConfig.apiBase}/locations', headers, {'location': locationName});
    if (item != null) {
      locations.add(item);
      notifyListeners();
    }
    return item;
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _fetchList(
    String url,
    Map<String, String> headers,
  ) async {
    try {
      final response = await http.get(Uri.parse(url), headers: headers);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is List) return List<Map<String, dynamic>>.from(body);
        final data = body['data'];
        if (data is List) return List<Map<String, dynamic>>.from(data);
      }
    } catch (e) {
      debugPrint('[PRODUCT] fetchList error ($url): $e');
    }
    return [];
  }

  String _parseError(String body) {
    try {
      final j = jsonDecode(body) as Map;
      if (j['message'] != null) return j['message'].toString();
      if (j['errors'] != null) {
        final errors = j['errors'] as Map;
        final first = errors.values.first;
        return first is List ? first.first.toString() : first.toString();
      }
    } catch (_) {}
    return 'An error occurred. Please try again.';
  }
}
