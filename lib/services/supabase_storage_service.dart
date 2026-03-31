import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

/// Uploads files to Supabase Storage via the S3-compatible API.
/// Uses AWS Signature Version 4 for authentication.
class SupabaseStorageService {
  static const _accessKey = AppConfig.supabaseS3AccessKeyId;
  static const _secretKey = AppConfig.supabaseS3SecretAccessKey;
  static const _region = AppConfig.supabaseS3Region;
  static const _endpoint = AppConfig.supabaseS3Endpoint;
  static const _bucket = AppConfig.supabaseS3Bucket;
  static const _publicUrl = AppConfig.supabasePublicUrl;

  /// Uploads [bytes] to the `products/` folder.
  /// [ext] should be 'jpg' or 'png'.
  /// Returns the public URL on success, null on failure.
  static Future<String?> uploadProductImage(
    Uint8List bytes,
    String ext,
  ) async {
    final key = 'products/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';
    final putUrl = Uri.parse('$_endpoint/$_bucket/$key');

    try {
      final headers = _signedHeaders(
        method: 'PUT',
        uri: putUrl,
        body: bytes,
        contentType: contentType,
      );

      final response = await http.put(
        putUrl,
        headers: headers,
        body: bytes,
      );

      debugPrint(
        '[STORAGE] PUT $putUrl → ${response.statusCode}: ${response.body}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return '$_publicUrl/$key';
      }

      debugPrint('[STORAGE] Upload failed: ${response.statusCode} ${response.body}');
      return null;
    } catch (e) {
      debugPrint('[STORAGE] Upload error: $e');
      return null;
    }
  }

  // ── AWS Signature Version 4 ─────────────────────────────────────────────────

  static Map<String, String> _signedHeaders({
    required String method,
    required Uri uri,
    required Uint8List body,
    required String contentType,
  }) {
    final now = DateTime.now().toUtc();
    final date = _fmtDate(now);
    final datetime = _fmtDatetime(now);
    final host = uri.host;
    final payloadHash = _hexSha256(body);

    // Canonical headers — must be lowercase and sorted
    final canonicalHeaders =
        'content-type:$contentType\n'
        'host:$host\n'
        'x-amz-content-sha256:$payloadHash\n'
        'x-amz-date:$datetime\n';

    const signedHeaderNames =
        'content-type;host;x-amz-content-sha256;x-amz-date';

    // Canonical URI: percent-encode each path segment (not slashes)
    final canonicalUri = uri.path.split('/').map(Uri.encodeComponent).join('/');

    final canonicalRequest = [
      method,
      canonicalUri,
      '', // query string
      canonicalHeaders,
      signedHeaderNames,
      payloadHash,
    ].join('\n');

    // String to sign
    final credentialScope = '$date/$_region/s3/aws4_request';
    final stringToSign = [
      'AWS4-HMAC-SHA256',
      datetime,
      credentialScope,
      _hexSha256(utf8.encode(canonicalRequest)),
    ].join('\n');

    // Signing key
    final kDate = _hmac(utf8.encode('AWS4$_secretKey'), date);
    final kRegion = _hmac(kDate, _region);
    final kService = _hmac(kRegion, 's3');
    final kSigning = _hmac(kService, 'aws4_request');

    final signature = _hex(_hmac(kSigning, stringToSign));

    return {
      'Authorization':
          'AWS4-HMAC-SHA256 '
          'Credential=$_accessKey/$credentialScope, '
          'SignedHeaders=$signedHeaderNames, '
          'Signature=$signature',
      'Content-Type': contentType,
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': datetime,
    };
  }

  static List<int> _hmac(List<int> key, String message) =>
      Hmac(sha256, key).convert(utf8.encode(message)).bytes;

  static String _hexSha256(List<int> data) => sha256.convert(data).toString();

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static String _fmtDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}'
      '${dt.month.toString().padLeft(2, '0')}'
      '${dt.day.toString().padLeft(2, '0')}';

  static String _fmtDatetime(DateTime dt) =>
      '${_fmtDate(dt)}T'
      '${dt.hour.toString().padLeft(2, '0')}'
      '${dt.minute.toString().padLeft(2, '0')}'
      '${dt.second.toString().padLeft(2, '0')}Z';
}
