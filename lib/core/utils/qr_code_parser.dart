enum QrParseErrorCode { empty, externalUrlBlocked, invalidFormat }

class QrParseResult {
  final bool isValid;
  final String raw;
  final String? version;
  final String? environment;
  final String? opaqueWorkerId;
  final QrParseErrorCode? errorCode;
  final String? errorMessage;

  const QrParseResult._({
    required this.isValid,
    required this.raw,
    this.version,
    this.environment,
    this.opaqueWorkerId,
    this.errorCode,
    this.errorMessage,
  });

  factory QrParseResult.valid({
    required String raw,
    required String version,
    required String environment,
    required String opaqueWorkerId,
  }) {
    return QrParseResult._(
      isValid: true,
      raw: raw,
      version: version,
      environment: environment,
      opaqueWorkerId: opaqueWorkerId,
    );
  }

  factory QrParseResult.invalid({
    required String raw,
    required QrParseErrorCode code,
    required String message,
  }) {
    return QrParseResult._(
      isValid: false,
      raw: raw,
      errorCode: code,
      errorMessage: message,
    );
  }
}

/// Validates Day 4 SafeSite QR Code payloads:
///   `SAFESITE:v1:DEMO:<opaque_worker_id>`
///
/// SECURITY:
/// - QR Codes are strictly used as worker identifiers (zero PII, passwords, or tokens).
/// - External URLs (`http://`, `https://`, `www.`, `javascript:`, etc.) are ALWAYS blocked
///   and NEVER opened automatically.
class SafeSiteQrParser {
  SafeSiteQrParser._();

  static final RegExp _validPattern = RegExp(
    r'^SAFESITE:(v1):(DEMO):([A-Za-z0-9_-]{4,48})$',
  );

  static bool looksLikeUrl(String input) {
    final lower = input.trim().toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.') ||
        lower.startsWith('javascript:') ||
        lower.startsWith('mailto:') ||
        lower.startsWith('tel:') ||
        lower.contains('://');
  }

  static QrParseResult parseScannedQr(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return QrParseResult.invalid(
        raw: trimmed,
        code: QrParseErrorCode.empty,
        message: '未讀取到有效的 QR Code 內容，請對準條碼後重新掃描。',
      );
    }

    if (looksLikeUrl(trimmed)) {
      return QrParseResult.invalid(
        raw: trimmed,
        code: QrParseErrorCode.externalUrlBlocked,
        message: '偵測到外部網址或非 SafeSite 人員條碼，基於安全原則已攔截，系統不會自動開啟陌生連結。',
      );
    }

    final match = _validPattern.firstMatch(trimmed);
    if (match == null) {
      return QrParseResult.invalid(
        raw: trimmed,
        code: QrParseErrorCode.invalidFormat,
        message: '無效的 SafeSite QR Code 格式（預期格式：SAFESITE:v1:DEMO:<識別碼>）。',
      );
    }

    return QrParseResult.valid(
      raw: trimmed,
      version: match.group(1)!,
      environment: match.group(2)!,
      opaqueWorkerId: match.group(3)!,
    );
  }

  /// Validates manual input (either worker code like `DEMO-W-075`, opaque ID, or pasted QR payload).
  static ({bool isValid, String value, bool isQrPayload, String? error})
  validateManualInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return (
        isValid: false,
        value: '',
        isQrPayload: false,
        error: '請輸入人員編號（例如 DEMO-W-075）或 SafeSite QR 識別碼。',
      );
    }

    if (looksLikeUrl(trimmed)) {
      return (
        isValid: false,
        value: trimmed,
        isQrPayload: false,
        error: '不可輸入外部網址，請輸入正確的人員編號或 SafeSite 識別碼。',
      );
    }

    if (trimmed.toUpperCase().startsWith('SAFESITE:')) {
      final parsed = parseScannedQr(trimmed);
      if (!parsed.isValid) {
        return (
          isValid: false,
          value: trimmed,
          isQrPayload: true,
          error: parsed.errorMessage,
        );
      }
      return (isValid: true, value: trimmed, isQrPayload: true, error: null);
    }

    if (trimmed.length < 3 || trimmed.length > 48) {
      return (
        isValid: false,
        value: trimmed,
        isQrPayload: false,
        error: '人員編號長度格式不符，請重新確認（例如 DEMO-W-075）。',
      );
    }

    return (isValid: true, value: trimmed, isQrPayload: false, error: null);
  }
}
