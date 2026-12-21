import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'storage/local_database.dart';
import 'pages/account_preview_page.dart';
import 'state/finance_provider.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.builder});
  final Widget Function(LocalDatabase, String?) builder;
  @override
  State<AuthGate> createState() => _Gate();
}

class _Gate extends State<AuthGate> {
  bool local = false;
  void leaveLocal() => setState(() => local = false);
  late final stream = FirebaseAuth.instance.authStateChanges();
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: stream,
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) {
        return const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      final user = s.data;
      if (user == null && !local) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.teal),
          home: AccountPreviewPage(onLocal: () => setState(() => local = true)),
        );
      }
      return Provider<_Gate>.value(
        value: this,
        child: _Session(
          key: ValueKey(user?.uid),
          uid: user?.uid,
          builder: widget.builder,
        ),
      );
    },
  );
}

class _Session extends StatefulWidget {
  const _Session({super.key, required this.uid, required this.builder});
  final String? uid;
  final Widget Function(LocalDatabase, String?) builder;
  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> {
  late final db = widget.uid == null
      ? LocalDatabase.open()
      : LocalDatabase.account(widget.uid!);
  @override
  void dispose() {
    db.then((d) => d.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LocalDatabase>(
    future: db,
    builder: (context, s) => s.hasData
        ? Provider.value(
            value: s.data!,
            child: widget.builder(s.data!, widget.uid),
          )
        : MaterialApp(
            home: Scaffold(
              body: Center(
                child: s.hasError
                    ? const Text('Data perangkat gagal dibuka.')
                    : const CircularProgressIndicator(),
              ),
            ),
          ),
  );
}

class AccountTile extends StatelessWidget {
  const AccountTile({super.key});
  @override
  Widget build(BuildContext context) {
    final gate = context.read<_Gate?>();
    if (gate == null) return const SizedBox.shrink();
    final user = FirebaseAuth.instance.currentUser;
    return ListTile(
      leading: const Icon(Icons.person_outline),
      title: Text(user?.email ?? 'Mode lokal'),
      subtitle: Text(user == null ? 'Masuk atau daftar' : 'Keluar dari akun'),
      onTap: () async {
        Navigator.pop(context);
        if (user == null) {
          gate.leaveLocal();
          return;
        }
        final db = context.read<LocalDatabase>();
        final messenger = ScaffoldMessenger.of(context);
        try {
          final devices = FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('devices');
          final id = await db.deviceId(() => devices.doc().id);
          await devices.doc(id).delete().timeout(const Duration(seconds: 6));
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Periksa koneksi untuk melepas notifikasi akun.'),
            ),
          );
          return;
        }
        await FirebaseAuth.instance.signOut();
      },
    );
  }
}

class CloudHome extends StatefulWidget {
  const CloudHome({super.key, required this.child});
  final Widget child;
  @override
  State<CloudHome> createState() => _Cloud();
}

class _Cloud extends State<CloudHome> {
  late final local = context.read<LocalDatabase>();
  late final finance = context.read<FinanceProvider>();
  late final root = FirebaseFirestore.instance
      .collection('users')
      .doc(local.owner!);
  late final records = root.collection('records');
  late final changes = records.snapshots(includeMetadataChanges: true);
  Timer? timer;
  StreamSubscription<String>? tokens;
  bool busy = false;
  String status = 'Memeriksa sinkronisasi';
  bool get active =>
      mounted && FirebaseAuth.instance.currentUser?.uid == local.owner;
  @override
  void initState() {
    super.initState();
    if (local.owner == null) return;
    finance.addListener(push);
    timer = Timer.periodic(const Duration(seconds: 20), (_) => push());
    push();
    // Android uses registration tokens for the Firebase Console test workflow.
    // ignore: deprecated_member_use
    tokens = FirebaseMessaging.instance.onTokenRefresh.listen(saveToken);
    registerDevice();
  }

  Future<void> registerDevice() async {
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await saveToken(token);
    } catch (_) {
      if (active) show('Token FCM belum tersedia');
    }
  }

  Future<void> saveToken(String token) async {
    if (!active) return;
    try {
      final device = await local.deviceId(
        () => root.collection('devices').doc().id,
      );
      if (active) {
        await root.collection('devices').doc(device).set({'token': token});
      }
    } catch (_) {
      if (active) show('Token notifikasi belum tersimpan');
    }
  }

  void show(String value) {
    if (mounted && status != value) setState(() => status = value);
  }

  @override
  void dispose() {
    timer?.cancel();
    tokens?.cancel();
    if (timer != null) finance.removeListener(push);
    super.dispose();
  }

  Future<void> push() async {
    if (busy || !active) return;
    busy = true;
    try {
      final db = local.connection;
      bool wrote = false;
      while (active) {
        final queue = await db.query('outbox', orderBy: 'seq', limit: 1);
        if (queue.isEmpty) break;
        show('Draf lokal menunggu sinkronisasi');
        final entry = queue.first,
            table = entry['entity'] as String,
            id = entry['rowid_local'];
        final rows = await db.query(table, where: 'id=?', whereArgs: [id]);
        if (!active) return;
        final doc = records.doc('${table}_$id');
        if (rows.isEmpty) {
          await doc.delete();
        } else {
          await doc.set({
            ...rows.first,
            'entity': table,
            if (table == 'transactions') 'sync_status': 'synced',
          });
        }
        if (!active) return;
        await local.ack(entry);
        wrote = true;
        if (active) await finance.loadMonth(finance.month);
      }
      if (wrote && active) {
        refresh(await records.get(const GetOptions(source: Source.server)));
      }
      show('Antrean lokal kosong');
    } catch (_) {
      show('Sinkronisasi tertunda. Akan dicoba lagi.');
    } finally {
      busy = false;
    }
  }

  QuerySnapshot<Map<String, dynamic>>? seen;
  Future<void> serial = Future.value();
  void refresh(QuerySnapshot<Map<String, dynamic>> snap) {
    if (identical(snap, seen) ||
        snap.metadata.isFromCache ||
        snap.metadata.hasPendingWrites) {
      return;
    }
    seen = snap;
    serial = serial
        .then((_) async {
          if (!active || !identical(seen, snap)) return;
          final updated = await local.merge(
            snap.docs.map((d) => d.data()).toList(),
          );
          if (updated && active) await finance.loadMonth(finance.month);
        })
        .catchError((Object e) {
          show('Gagal membaca data cloud');
        });
  }

  @override
  Widget build(BuildContext context) {
    if (local.owner == null) return widget.child;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: changes,
      builder: (context, s) {
        if (s.hasData) refresh(s.data!);
        return Column(
          children: [
            Expanded(child: widget.child),
            Material(
              child: SafeArea(
                top: false,
                child: Text(
                  s.hasError
                      ? 'Firestore tidak tersedia'
                      : s.data?.metadata.isFromCache == true
                      ? 'Mode lokal · $status'
                      : status,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
