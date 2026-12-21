import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/pages/notifications_page.dart';
import 'package:kasku/services/notification_service.dart';
import 'package:provider/provider.dart';

class _TestNotifications extends NotificationService {
  bool requested = false;

  @override
  Future<void> requestPermission() async {
    requested = true;
  }
}

void main() {
  testWidgets('Notification page offers an explicit permission action', (
    tester,
  ) async {
    final notifications = _TestNotifications();
    await tester.pumpWidget(
      ChangeNotifierProvider<NotificationService>.value(
        value: notifications,
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    expect(find.text('Pemberitahuan'), findsOneWidget);
    await tester.tap(find.text('Izinkan notifikasi'));
    expect(notifications.requested, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    notifications.dispose();
  });
}
