import 'package:flutter/material.dart';

import '../../core/ui.dart';
import '../../data/api.dart';
import '../../models/models.dart';
import '../../services/photo_service.dart';
import '../../widgets/poll_builder.dart';
import 'photo_manager_screen.dart';
import '../../core/app_colors.dart';

/// Tambah atau ubah kamar homestay (cabang, harga per malam, kapasitas, fasilitas).
class HomestayFormScreen extends StatefulWidget {
  const HomestayFormScreen({super.key, this.homestay});
  final Homestay? homestay;

  @override
  State<HomestayFormScreen> createState() => _HomestayFormScreenState();
}

class _HomestayFormScreenState extends State<HomestayFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.homestay?.name);
  late final _price = TextEditingController(
      text: widget.homestay == null ? '' : widget.homestay!.price.toString());
  late final _capacity = TextEditingController(
      text: widget.homestay == null
          ? ''
          : widget.homestay!.capacity.toString());
  late final _facilities = TextEditingController(
      text: widget.homestay?.facilities.join(', ') ?? '');
  late bool _active = widget.homestay?.active ?? true;
  String? _branchId;
  bool _busy = false;

  bool get _editing => widget.homestay != null;

  @override
  void initState() {
    super.initState();
    _branchId = widget.homestay?.branchId;
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _capacity, _facilities]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_branchId == null) {
      showMsg(context, 'Pilih cabang dulu');
      return;
    }
    setState(() => _busy = true);
    final data = <String, dynamic>{
      'branchId': _branchId,
      'name': _name.text.trim(),
      'pricePerNight': num.parse(_price.text.replaceAll('.', '').trim()),
      'capacity': int.parse(_capacity.text.trim()),
      'facilities': _facilities.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      'active': _active,
    };
    try {
      if (_editing) {
        await Api.instance.update('homestays', widget.homestay!.id, data);
        if (mounted) Navigator.of(context).pop();
      } else {
        final newId = await Api.instance.create('homestays', data);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => PhotoManagerScreen(
                collection: 'homestays',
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
    final ok = await askConfirm(context, 'Hapus kamar?',
        'Kamar dan semua fotonya akan dihapus permanen. Pesanan yang sudah ada tidak ikut dihapus.',
        yes: 'Hapus');
    if (!ok || !mounted) return;
    final done = await runSafe(context,
        () => PhotoService().deleteAll('homestays', widget.homestay!.id));
    if (done && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Ubah kamar' : 'Tambah kamar')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Cabang',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              PollBuilder<List<Map<String, dynamic>>>(
                fetch: Api.instance.branches,
                builder: (context, snap) {
                  if (!snap.hasData) return const LinearProgressIndicator();
                  final branches = snap.data!.map(Branch.fromMap).toList()
                    ..sort((a, b) => a.name.compareTo(b.name));
                  return Wrap(
                    spacing: 8,
                    children: branches
                        .map((b) => ChoiceChip(
                              label: Text(b.name),
                              selected: _branchId == b.id,
                              onSelected: (_) =>
                                  setState(() => _branchId = b.id),
                            ))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama kamar'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Isi nama' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Harga / malam (Rp)'),
                      validator: (v) =>
                          num.tryParse((v ?? '').replaceAll('.', '').trim()) ==
                                  null
                              ? 'Isi angka'
                              : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _capacity,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Kapasitas tamu'),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        return (n == null || n < 1) ? 'Isi angka' : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _facilities,
                decoration: const InputDecoration(
                  labelText: 'Fasilitas',
                  helperText: 'Pisahkan dengan koma: WiFi, AC, Air panas',
                ),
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
                  child: const Text('Hapus kamar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
