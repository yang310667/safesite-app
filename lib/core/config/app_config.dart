enum AppEnvironment { development, production }

/// Configurable image compression and upload limits (Day 2).
class PhotoUploadPolicy {
  const PhotoUploadPolicy._();

  static const int maxLongEdgePx = int.fromEnvironment(
    'PHOTO_MAX_LONG_EDGE',
    defaultValue: 1920,
  );
  static const int jpegQuality = int.fromEnvironment(
    'PHOTO_JPEG_QUALITY',
    defaultValue: 86,
  );
  static const int maxFileSizeBytes = int.fromEnvironment(
    'PHOTO_MAX_SIZE_BYTES',
    defaultValue: 5 * 1024 * 1024, // 5 MB
  );
  static const int maxRetryCount = 3;
  static const String defaultProjectId = 'PROJ-DEMO-01';
}

/// Centralized environment and API endpoint configuration.
/// API keys and test upload tokens are strictly NEVER hardcoded in Flutter or APK.
class AppConfig {
  AppConfig._();

  static const String productionApiBaseUrl =
      'https://safesite-regulation-worker.yanglo100379.workers.dev';
  static const String developmentApiBaseUrl = 'http://127.0.0.1:8787';

  static const String _envDefine = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  static const String _customApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static AppEnvironment get environment {
    return _envDefine.toLowerCase() == 'development'
        ? AppEnvironment.development
        : AppEnvironment.production;
  }

  static String get environmentLabel =>
      environment == AppEnvironment.development ? 'Development' : 'Production';

  static String get apiBaseUrl {
    if (_customApiBaseUrl.trim().isNotEmpty) {
      return _customApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    return environment == AppEnvironment.development
        ? developmentApiBaseUrl
        : productionApiBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 30);

  static const String appDisplayName = 'SafeSite';
  static const String appSubtitle = '智慧工地安全管理行動助手';
  static const String webPlatformUrl = 'https://yang310667.github.io/safesite/';
  static const String mojLawBaseUrl = 'https://law.moj.gov.tw/';
}
