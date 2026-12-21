import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/pages/account_preview_page.dart';

void main() {
  testWidgets('Account form switches between login and registration', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AccountPreviewPage()));
    expect(find.text('Masuk ke KasKu'), findsOneWidget);
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar akun'), findsOneWidget);
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan email yang valid.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke KasKu'), findsOneWidget);
  });
}
