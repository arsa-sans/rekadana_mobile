import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rekadana_mobile/core/constants/api_endpoints.dart';
import 'package:rekadana_mobile/core/storage/secure_storage_service.dart';
import 'package:rekadana_mobile/features/auth/login_screen.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('defaultBaseUrl points to production Vercel URL', () {
    expect(ApiEndpoints.defaultBaseUrl, 'https://reka-dana.vercel.app');
  });

  testWidgets('LoginScreen server settings dialog validates, saves, resets, and cancels', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final settingsBtn = find.byIcon(Icons.settings_outlined);
    expect(settingsBtn, findsOneWidget);
    expect(find.text('Masuk ke Akun'), findsOneWidget);

    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan Alamat Server'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).controller.text,
      ApiEndpoints.productionBaseUrl,
    );

    // Invalid URL keeps dialog open and surfaces validation error.
    await tester.enterText(find.byType(TextFormField).last, 'invalid-host');
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Gunakan URL lengkap dengan awalan http:// atau https://.'), findsOneWidget);
    expect(find.text('Pengaturan Alamat Server'), findsOneWidget);

    // Valid custom URL normalizes trailing slash and persists.
    await tester.enterText(find.byType(TextFormField).last, 'http://10.0.2.2:3000/');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan Alamat Server'), findsNothing);
    expect(await SecureStorageService().getBaseUrl(), 'http://10.0.2.2:3000');

    // Reopen dialog, reset to production, and cancel leaves saved custom URL intact.
    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset ke server produksi'));
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).controller.text,
      ApiEndpoints.productionBaseUrl,
    );

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(await SecureStorageService().getBaseUrl(), 'http://10.0.2.2:3000');

    // Reopen dialog, reset to production, and save clears custom override.
    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset ke server produksi'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(await SecureStorageService().getBaseUrl(), ApiEndpoints.productionBaseUrl);

    // Escape closes an open dialog for keyboard navigation.
    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan Alamat Server'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan Alamat Server'), findsNothing);
  });
}
