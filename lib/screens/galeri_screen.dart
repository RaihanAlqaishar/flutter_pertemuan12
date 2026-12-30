import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../widgets/foto_card.dart';
import 'daftar_berkas_screen.dart';
import 'detail_foto_screen.dart';

class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DokumentasiProvider>().muat();
      }
    });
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

  Future<void> _ambilFoto(bool dariKamera) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<DokumentasiProvider>();

    final berhasil = await provider.ambilDanSimpanFoto(dariKamera: dariKamera);
    if (!mounted) return;

    final pesan = berhasil
        ? 'Foto tersimpan permanen.'
        : (provider.pesanError ?? 'Pengambilan foto dibatalkan.');

    messenger.showSnackBar(SnackBar(content: Text(pesan)));
  }

  void _bukaDetail(FotoDokumentasi foto) {
    final path = _pathAktif(foto);
    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Path foto tidak tersedia.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(
          foto: foto,
          pathFoto: path,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dokumentasi Lapangan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Daftar Berkas',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DaftarBerkasScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.photo_library),
            tooltip: 'Pilih dari Galeri',
            onPressed: provider.memuat ? null : () => _ambilFoto(false),
          ),
        ],
      ),
      body: _bangunBody(provider),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.memuat ? null : () => _ambilFoto(true),
        tooltip: 'Ambil Foto',
        child: const Icon(Icons.camera_alt),
      ),
    );
  }

  Widget _bangunBody(DokumentasiProvider provider) {
    if (provider.memuat && provider.daftar.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.daftar.isEmpty) {
      return const Center(
        child: Text('Belum ada foto. Ambil foto pertama Anda.'),
      );
    }

    return Stack(
      children: [
        GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: provider.daftar.length,
          itemBuilder: (context, indeks) {
            final foto = provider.daftar[indeks];
            return FotoCard(
              foto: foto,
              onTap: () => _bukaDetail(foto),
            );
          },
        ),
        if (provider.memuat)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}