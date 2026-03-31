/// App-wide configuration.
/// Change these values when deploying to staging or production.
class AppConfig {
  AppConfig._();

  // ── API ────────────────────────────────────────────────────────────────────

  /// Base URL for the pantry-atlas API (no trailing slash).
  /// Android emulator  → 10.0.2.2  (localhost on host machine)
  /// iOS simulator     → 127.0.0.1
  /// Physical device   → your machine's LAN IP, e.g. 192.168.1.x
  /// Production        → http://pantryatlas.com/api
  static const String apiBase = 'http://192.168.1.107:8000/api';

  // ── Pagination ─────────────────────────────────────────────────────────────

  /// Default page size used by list screens.
  static const int pageSize = 50;

  // ── App ────────────────────────────────────────────────────────────────────

  static const String appName = 'Pantry Atlas';
  static const String appVersion = '1.0.0';
  static const String onboardingUrl =
      'https://staging.pantryatlas.com/create-business';

  // ── Supabase S3-compatible Storage ─────────────────────────────────────────
  // Credentials from Supabase project settings → Storage → S3 Access
  static const String supabaseS3AccessKeyId =
      'ac589c90bd930773ec9be6f8fb439c83'; // full key here
  static const String supabaseS3SecretAccessKey =
      '17215f8ca2dd5f8352d9c65a10693d1446a517da86d025f0fc145dc2296b0ae1'; // full secret here
  static const String supabaseS3Region = 'ap-southeast-2';
  static const String supabaseS3Endpoint =
      'https://zrajjobixtouwrxmjtyx.storage.supabase.co/storage/v1/s3';
  static const String supabaseS3Bucket = 'photos';
  static const String supabasePublicUrl =
      'https://zrajjobixtouwrxmjtyx.supabase.co/storage/v1/object/public/photos';
}
