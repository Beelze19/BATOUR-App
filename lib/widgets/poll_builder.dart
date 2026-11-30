import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../data/api.dart';

/// Mengambil data dari server, lalu memperbaruinya otomatis tiap beberapa detik
/// dan setiap kali ada perubahan data (tambah/ubah/hapus) di aplikasi.
/// Pengganti StreamBuilder untuk data dari server PHP.
class PollBuilder<T> extends StatefulWidget {
  const PollBuilder({
    super.key,
    required this.fetch,
    required this.builder,
    this.every,
    this.watchKey,
  });

  final Future<T> Function() fetch;
  final Widget Function(BuildContext context, AsyncSnapshot<T> snap) builder;
  final Duration? every;

  /// Bila nilai ini berubah, data diambil ulang (misal: ganti cabang).
  final Object? watchKey;

  @override
  State<PollBuilder<T>> createState() => _PollBuilderState<T>();
}

class _PollBuilderState<T> extends State<PollBuilder<T>> {
  AsyncSnapshot<T> _snap = AsyncSnapshot<T>.waiting();
  Timer? _timer;
  bool _busy = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(widget.every ?? AppConfig.pollInterval, (_) => _load());
    Refresh.instance.addListener(_load);
  }

  @override
  void didUpdateWidget(covariant PollBuilder<T> old) {
    super.didUpdateWidget(old);
    if (widget.watchKey != old.watchKey) {
      _gen++;
      _busy = false;
      _snap = AsyncSnapshot<T>.waiting();
      _load();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    Refresh.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy) return;
    _busy = true;
    final gen = _gen;
    try {
      final v = await widget.fetch();
      if (!mounted || gen != _gen) return;
      setState(() => _snap = AsyncSnapshot<T>.withData(ConnectionState.active, v));
    } catch (e, st) {
      if (!mounted || gen != _gen) return;
      // Jika sudah ada data, gangguan sesaat tidak menghapus tampilan.
      if (!_snap.hasData) {
        setState(() => _snap = AsyncSnapshot<T>.withError(ConnectionState.active, e, st));
      }
    } finally {
      if (gen == _gen) _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _snap);
}
