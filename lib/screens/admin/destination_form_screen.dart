import 'package:flutter/material.dart';

import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../services/photo_service.dart';
import 'photo_manager_screen.dart';
import '../../core/app_colors.dart';

/// Tambah atau ubah destinasi (harga, jam buka, deskripsi, status).
class DestinationFormScreen extends StatefulWidget {
  const DestinationFormScreen({super.key, this.destination});
  final Destination? destination;

  @override
  State<DestinationFormScreen> createState() => _DestinationFormScreenState();
}

class _DestinationFormScreenState extends State<DestinationFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.destination?.name);
  late final _category =
      TextEditingController(text: widget.destination?.category);
  late final _price = TextEditingController(
      text: widget.destination == null
          ? ''
          : widget.destination!.price.toString());
  late final _hours =
      TextEditingController(text: widget.destination?.openHours);
  late final _desc =
      TextEditingController(text: widget.destination?.description);
  late bool _active = widget.destination?.active ?? true;
  bool _busy = false;

  bool get _editing => widget.destination != null;

  @override
  void dispose() {
    for (final c in [_name, _category, _price, _hours, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'category': _category.text.trim(),
      'price': num.parse(_price.text.replaceAll('.', '').trim()),
      'openHours': _hours.text.trim(),
      'description': _desc.text.trim(),
      'active': _active,
    };
    try {
      if (_editing) {
        await Api.instance.update('destinations', widget.destination!.id, data);
        if (mounted) Navigator.of(context).pop();
      } else {
        final newId = await Api.instance.create('destinations', data);
        if (!mounted) return;
        // Lanjut ke pengelolaan foto untuk destinasi baru.
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => PhotoManagerScreen(
                collection: 'destinations',
                docId: newId,
                title: _name.text.trim())));
      }
    } catch (e) {
      if (mounted) showMsg(context, cleanError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await askConfirm(context, 'Hapus destinasi?',
        'Destinasi dan semua fotonya akan dihapus permanen.',
        yes: 'Hapus');
    if (!ok || !mounted) return;
    final done = await runSafe(context,
        () => PhotoService().deleteAll('destinations', widget.destination!.id));
    if (done && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(_editing ? 'Ubah destinasi' : 'Tambah destinasi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _name,
                decoration:
                    const InputDecoration(labelText: 'Nama destinasi'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Isi nama' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Isi kategori' : null,
              ),
              Wrap(
                spacing: 8,
                children: ['Pantai', 'Kuliner', 'Sejarah', 'Belanja', 'Alam']
                    .map((c) => ActionChip(
                        label: Text(c),
                        onPressed: () => setState(() => _category.text = c)))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Harga tiket (Rp)'),
                validator: (v) => num.tryParse((v ?? '').replaceAll('.', '').trim()) ==
                        null
                    ? 'Isi angka'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hours,
                decoration: const InputDecoration(
                    labelText: 'Jam buka', hintText: '08.00 - 17.00'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _desc,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Deskripsi'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan di aplikasi pengguna'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _busy ? null : _save,
                child: Text(_editing ? 'Simpan' : 'Simpan dan tambah foto'),
              ),
              if (_editing) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: context.c.danger,
                      side: BorderSide(color: context.c.danger)),
                  onPressed: _busy ? null : _delete,
                  child: const Text('Hapus destinasi'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
