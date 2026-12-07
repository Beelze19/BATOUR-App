import 'package:flutter/material.dart';

import '../core/theme_controller.dart';

/// Pilihan Terang / Gelap / Sistem.
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode_outlined),
              label: Text('Terang')),
          ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode_outlined),
              label: Text('Gelap')),
          ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.brightness_auto_outlined),
              label: Text('Sistem')),
        ],
        selected: {ThemeController.instance.mode},
        onSelectionChanged: (s) => ThemeController.instance.set(s.first),
      ),
    );
  }
}

/// Tombol ikon yang membuka pilihan tampilan (dipakai di panel admin).
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Tampilan',
      icon: const Icon(Icons.brightness_6_outlined),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Tampilan'),
          content: const ThemeModePicker(),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c), child: const Text('Selesai')),
          ],
        ),
      ),
    );
  }
}
