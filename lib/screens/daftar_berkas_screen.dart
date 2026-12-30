import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import 'detail_foto_screen.dart';

class DaftarBerkasScreen extends StatefulWidget {
  const DaftarBerkasScreen({super.key});

  @override
  State<DaftarBerkasScreen> createState() => _DaftarBerkasScreenState();
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<(File, int, DateTime)>> _berkasFuture;

  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  String? _pathAktif(FotoDokumentasi foto) {
    if (foto.pathPermanen != null && foto.pathPermanen!.isNotEmpty) {
      return foto.pathPermanen;
    }
    if (foto.pathFoto.isNotEmpty) {
      return foto.pathFoto;
    }
    return null;
  }

  Future<List<(File, int, DateTime)>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final hasil = <(File, int, DateTime)>[];

    for (final b in berkas) {
      try {
        final stat = await b.stat();
        hasil.add((b, stat.size, stat.modified));
      } on FileSystemException {
        // Lewati berkas yang terhapus atau tidak dapat diakses saat proses baca.
      }
    }
    return hasil;
  }

  void _segarkan() {
    if (!mounted) return;
    setState(() {
      _berkasFuture = _muatBerkas();
    });
  }

  bool _berkasGambar(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  Future<void> _konfirmasiHapus(File berkas) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<DokumentasiProvider>();

    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Berkas'),
        content: Text('Hapus ${namaBerkas(berkas.path)} dari penyimpanan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju != true || !mounted) return;

    try {
      await provider.hapusBerkasDariPath(berkas.path);
      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(content: Text('Berkas dihapus dari penyimpanan.')),
      );
      _segarkan();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menghapus berkas: $e')),
      );
    }
  }

  void _bukaDetailGambar(File berkas) {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final provider = context.read<DokumentasiProvider>();

    final cocok = provider.daftar.where(
      (item) => _pathAktif(item) == berkas.path,
    );

    if (cocok.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Metadata foto tidak ditemukan.')),
      );
      return;
    }

    final foto = cocok.first;
    final pathFoto = _pathAktif(foto) ?? berkas.path;

    navigator
        .push(
          MaterialPageRoute(
            builder: (_) => DetailFotoScreen(
              foto: foto,
              pathFoto: pathFoto,
            ),
          ),
        )
        .then((_) {
      if (mounted) _segarkan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
        ],
      ),
      body: FutureBuilder<List<(File, int, DateTime)>>(
        future: _berkasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal membaca berkas: ${snapshot.error}'),
            );
          }

          final daftar = snapshot.data ?? [];
          if (daftar.isEmpty) {
            return const Center(
              child: Text('Belum ada berkas di penyimpanan permanen.'),
            );
          }

          return ListView.builder(
            itemCount: daftar.length,
            itemBuilder: (context, indeks) {
              final (berkas, ukuran, diubah) = daftar[indeks];
              final gambar = _berkasGambar(berkas.path);

              return ListTile(
                leading: gambar
                    ? Image.file(
                        berkas,
                        width: 56,
                        height: 56,
                        cacheWidth: 168,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.broken_image, size: 40),
                      )
                    : const Icon(Icons.description, size: 40),
                title: Text(namaBerkas(berkas.path)),
                subtitle: Text(
                  '${formatUkuran(ukuran)} • ${formatTanggal(diubah)}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus berkas',
                  onPressed: () => _konfirmasiHapus(berkas),
                ),
                onTap: gambar ? () => _bukaDetailGambar(berkas) : null,
              );
            },
          );
        },
      ),
    );
  }
}