import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AccountPreviewPage extends StatefulWidget {
  const AccountPreviewPage({super.key, this.onLocal});
  final VoidCallback? onLocal;
  @override
  State<AccountPreviewPage> createState() => _AccountState();
}

class _AccountState extends State<AccountPreviewPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false, hidden = true;
  String? message;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false}) async {
    if (busy) return;
    final address = email.text.trim(), secret = password.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      setState(() => message = 'Masukkan email yang valid.');
      return;
    }
    if (!reset && (secret.isEmpty || register && secret.length < 6)) {
      setState(() => message = 'Masukkan kata sandi minimal 6 karakter.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (reset) {
        await auth.sendPasswordResetEmail(email: address);
        message =
            'Jika akun tersedia, cek email untuk mengatur ulang kata sandi.';
      } else if (register) {
        await auth.createUserWithEmailAndPassword(
          email: address,
          password: secret,
        );
      } else {
        await auth.signInWithEmailAndPassword(email: address, password: secret);
      }
    } on FirebaseAuthException catch (e) {
      message = switch (e.code) {
        'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
        'weak-password' => 'Gunakan kata sandi yang lebih kuat.',
        'network-request-failed' => 'Periksa koneksi internet.',
        'operation-not-allowed' ||
        'configuration-not-found' => 'Login email belum aktif di Firebase.',
        'too-many-requests' => 'Tunggu sebentar sebelum mencoba lagi.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Periksa email dan kata sandi.',
        _ => 'Permintaan gagal (${e.code}).',
      };
    } catch (_) {
      message = 'Layanan akun belum tersedia.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('KasKu')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                register ? 'Daftar akun' : 'Masuk ke KasKu',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Transaksi dan anggaran akun akan disinkronkan ke Firebase. Data lokal lama tetap terpisah.',
              ),
              const SizedBox(height: 24),
              TextField(
                controller: email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: password,
                enabled: !busy,
                obscureText: hidden,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Kata sandi',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Tampilkan atau sembunyikan',
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(
                      hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (!register)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : () => submit(reset: true),
                    child: const Text('Lupa kata sandi?'),
                  ),
                ),
              if (message != null)
                Semantics(liveRegion: true, child: Text(message!)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : () => submit(),
                child: Text(
                  busy
                      ? 'Memproses...'
                      : register
                      ? 'Daftar'
                      : 'Masuk',
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        register = !register;
                        message = null;
                        password.clear();
                      }),
                child: Text(
                  register
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Daftar',
                ),
              ),
              if (widget.onLocal != null)
                OutlinedButton(
                  onPressed: busy ? null : widget.onLocal,
                  child: const Text('Buka data lokal perangkat'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
