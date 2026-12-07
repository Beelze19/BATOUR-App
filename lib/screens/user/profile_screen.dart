import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_config.dart';
import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../../data/api.dart';
import '../../services/auth_service.dart';
import '../../widgets/theme_mode_picker.dart';
import '../../core/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final oldC = TextEditingController();
    final newC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ubah password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldC,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password lama'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: newC,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password baru (min. 6 karakter)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    final oldPass = oldC.text;
    final newPass = newC.text;
    oldC.dispose();
    newC.dispose();
    if (ok != true || !context.mounted) return;
    await runSafe(context, () => AuthService().changePassword(oldPass, newPass),
        success: 'Password diperbarui');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Session.instance,
        builder: (context, _) {
          final user = Session.instance;
          final name = user.name;
          final phone = user.phone;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Profil',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Panel(
                padding: 16,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: kTeal,
                      child: Text(
                        name.isEmpty ? '?' : name[0].toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          Text(user.email,
                              style: TextStyle(
                                  fontSize: 13, color: context.c.muted)),
                          Text(phone,
                              style: TextStyle(
                                  fontSize: 13, color: context.c.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Panel(
                padding: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Tampilan',
                        style:
                            TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    SizedBox(height: 10),
                    ThemeModePicker(),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Panel(
                padding: 0,
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Ubah data diri'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final n = await askText(
                            context, 'Ubah nama', 'Nama lengkap',
                            initial: name);
                        if (n == null || n.isEmpty || !context.mounted) return;
                        await runSafe(
                            context, () => Api.instance.updateProfile(name: n),
                            success: 'Nama diperbarui');
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Ubah no. HP'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final p = await askText(
                            context, 'Ubah no. HP', 'No. HP / WhatsApp',
                            initial: phone);
                        if (p == null || p.isEmpty || !context.mounted) return;
                        await runSafe(
                            context, () => Api.instance.updateProfile(phone: p),
                            success: 'No. HP diperbarui');
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Ubah password'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _changePassword(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Hubungi admin (WhatsApp)'),
                      subtitle: const Text(AppConfig.adminWhatsapp),
                      trailing: const Icon(Icons.copy, size: 18),
                      onTap: () async {
                        await Clipboard.setData(
                            const ClipboardData(text: AppConfig.adminWhatsapp));
                        if (context.mounted) showMsg(context, 'Nomor disalin');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.c.danger,
                  side: BorderSide(color: context.c.danger),
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () async {
                  if (await askConfirm(context, 'Keluar?',
                      'Anda perlu login lagi untuk memakai aplikasi.',
                      yes: 'Keluar')) {
                    await AuthService().signOut();
                  }
                },
                child: const Text('Keluar'),
              ),
            ],
          );
        },
      ),
    );
  }
}
