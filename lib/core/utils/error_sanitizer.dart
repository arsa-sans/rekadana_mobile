import '../network/api_client.dart';

/// Sanitizes network and system exceptions into plain Indonesian messages
/// so internal infrastructure, URLs, or stack traces never reach the UI.
class ErrorSanitizer {
  ErrorSanitizer._();

  static final RegExp _leakPattern = RegExp(
    r'neon|vercel|postgres|postgresql|drizzle|sql|prisma|supabase|s3|r2|'
    r'bucket|presigned|idempoten|cold\s*start|suspend|socketexception|'
    r'dioexception|handshakeexception|certificateverifyfailed|clientexception|'
    r'httpexception|endpoint|base\s*url|localhost|127\.0\.0\.1|10\.0\.2\.2|'
    r'https?://|stack\s*trace|#0\s+|dart:|package:|reka-dana\.vercel\.app',
    caseSensitive: false,
  );

  static final RegExp _statusCodePattern = RegExp(
    r'\b(?:http\s*)?(?:status\s*code\s*)?(?:400|401|403|404|409|413|415|422|429|500|502|503|504)\b',
    caseSensitive: false,
  );

  static String friendlyMessage(
    Object? error, {
    String fallback = 'Terjadi gangguan. Silakan coba beberapa saat lagi.',
  }) {
    if (error == null) return fallback;

    if (error is ApiException) {
      return sanitizeText(error.message, fallback: fallback);
    }

    final raw = error.toString();
    return sanitizeText(raw, fallback: fallback);
  }

  static String sanitizeText(
    String raw, {
    String fallback = 'Terjadi gangguan. Silakan coba beberapa saat lagi.',
  }) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return fallback;

    // Strip common Dart Exception prefixes.
    for (final prefix in const ['Exception: ', 'ApiException: ', 'FormatException: ']) {
      if (cleaned.startsWith(prefix)) {
        cleaned = cleaned.substring(prefix.length).trim();
      }
    }

    if (cleaned.isEmpty) return fallback;

    if (_leakPattern.hasMatch(cleaned)) {
      return fallback;
    }

    // Remove embedded status numbers from generic messages while keeping valid numbers like amounts.
    if (cleaned.toLowerCase().contains('http') || _statusCodePattern.hasMatch(cleaned)) {
      if (cleaned.toLowerCase().contains('gagal') ||
          cleaned.toLowerCase().contains('kesalahan') ||
          cleaned.toLowerCase().contains('tidak ditemukan')) {
        return fallback;
      }
    }

    // Never show raw multiline traces or overly long diagnostic dumps.
    if (cleaned.contains('\n') || cleaned.length > 220) {
      return fallback;
    }

    return cleaned;
  }
}
