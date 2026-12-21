import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pemberitahuan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FilledButton.tonalIcon(
            onPressed: notifications.requestPermission,
            icon: const Icon(Icons.notifications_outlined),
            label: const Text('Izinkan notifikasi'),
          ),
          if (notifications.status != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(notifications.status!),
            ),
          const SizedBox(height: 20),
          if (notifications.notices.isEmpty)
            const Text('Belum ada pemberitahuan yang diterima selama sesi ini.')
          else
            for (final notice in notifications.notices)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(notice.title),
                  subtitle: Text(notice.body),
                ),
              ),
        ],
      ),
    );
  }
}
