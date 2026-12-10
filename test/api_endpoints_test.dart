import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekadana_mobile/core/constants/api_endpoints.dart';
import 'package:rekadana_mobile/core/constants/app_theme.dart';
import 'package:rekadana_mobile/core/network/api_client.dart';
import 'package:rekadana_mobile/core/storage/secure_storage_service.dart';
import 'package:rekadana_mobile/core/utils/error_sanitizer.dart';
import 'package:rekadana_mobile/features/auth/login_screen.dart';
import 'package:rekadana_mobile/features/expenses/expense_service.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'custom_base_url': 'http://10.0.2.2:3000',
    });
  });

  test('ApiEndpoints.baseUrl is locked to HTTPS production host', () {
    expect(ApiEndpoints.baseUrl, 'https://reka-dana.vercel.app');
    final uri = Uri.parse(ApiEndpoints.baseUrl);
    expect(uri.scheme, 'https');
  });

  test('SecureStorageService.purgeLegacyServerOverride deletes legacy custom_base_url', () async {
    const rawStorage = FlutterSecureStorage();
    expect(await rawStorage.read(key: 'custom_base_url'), 'http://10.0.2.2:3000');

    await SecureStorageService().purgeLegacyServerOverride();
    expect(await rawStorage.read(key: 'custom_base_url'), isNull);
  });

  testWidgets('LoginScreen exposes zero server configuration controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Pengaturan Server'), findsNothing);
    expect(find.text('Pengaturan Alamat Server'), findsNothing);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar akun baru'), findsOneWidget);
  });

  group('Security hardening helpers', () {
    test('ErrorSanitizer blocks leaked system/infrastructure strings', () {
      const fallback = 'Terjadi gangguan. Silakan coba beberapa saat lagi.';
      final leakedSamples = [
        'database Neon dalam mode suspend',
        'pemulihan cold start Vercel',
        'SocketException: Failed host lookup https://reka-dana.vercel.app',
        'DioException [bad response]: http://10.0.2.2:3000/api/v1/login',
        'Exception: Postgres SQL drizzle error at #0 main.dart:12',
        'Gagal replay idempotensi pembayaran',
      ];

      for (final raw in leakedSamples) {
        expect(ErrorSanitizer.friendlyMessage(raw), fallback);
      }

      expect(
        ErrorSanitizer.friendlyMessage('Email atau kata sandi tidak sesuai.'),
        'Email atau kata sandi tidak sesuai.',
      );
    });

    test('ApiClient.isAllowedExternalDownloadUrl enforces HTTPS and blocks private/local hosts', () {
      expect(
        ApiClient.isAllowedExternalDownloadUrl(
          'https://storage.example.com/bucket/nota.pdf?sig=abc',
        ),
        isTrue,
      );

      expect(ApiClient.isAllowedExternalDownloadUrl('http://storage.example.com/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://localhost/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://127.0.0.1/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://10.0.2.2/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://192.168.1.10/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://169.254.169.254/latest'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://[::1]/file.pdf'), isFalse);
      expect(ApiClient.isAllowedExternalDownloadUrl('https://db.internal/file.pdf'), isFalse);
    });

    test('ExpenseService.validateEvidenceHeader checks genuine magic bytes', () {
      expect(
        ExpenseService.validateEvidenceHeader(
          [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34],
          extension: '.pdf',
        )?.mimeType,
        'application/pdf',
      );
      expect(
        ExpenseService.validateEvidenceHeader(
          [0xFF, 0xD8, 0xFF, 0xE0],
          extension: '.jpg',
        )?.mimeType,
        'image/jpeg',
      );
      expect(
        ExpenseService.validateEvidenceHeader(
          [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
          extension: '.png',
        )?.mimeType,
        'image/png',
      );

      // Spoofed executable or HTML disguised as PNG must be rejected.
      expect(
        ExpenseService.validateEvidenceHeader(
          '<html><script>alert(1)</script>'.codeUnits,
          extension: '.png',
        ),
        isNull,
      );
      expect(
        ExpenseService.validateEvidenceHeader(
          [0x4D, 0x5A, 0x90, 0x00],
          extension: '.pdf',
        ),
        isNull,
      );
    });
  });
}
