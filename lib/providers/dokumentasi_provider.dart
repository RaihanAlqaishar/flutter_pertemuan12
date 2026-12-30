import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/foto_dokumentasi.dart';
import '../repositories/dokumentasi_repository.dart';

class DokumentasiProvider extends ChangeNotifier {
  final DokumentasiRepository _repository;
  final ImagePicker _picker = ImagePicker();

  DokumentasiProvider({DokumentasiRepository? repository})
      : _repository = repository ?? DokumentasiRepository();

  List<FotoDokumentasi> _daftar = [];
  List<FotoDokumentasi> get daftar => List.unmodifiable(_daftar);

  bool _memuat = false;
  bool get memuat => _memuat;

  String? _pesanError;
  String? get pesanError => _pesanError;

  Future<void> muat() async {
    _memuat = true;
    _pesanError = null;
    notifyListeners();

    try {
      _daftar = await _repository.getAll();
    } catch (e) {
      _pesanError = 'Gagal memuat data: $e';
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  Future<void> tambah(FotoDokumentasi foto) async {
    await _repository.insert(foto);
    await muat();
  }

  Future<void> perbarui(FotoDokumentasi foto) async {
    await _repository.update(foto);
    await muat();
  }

  Future<void> hapus(FotoDokumentasi foto) async {
    await _repository.delete(foto.id);

    final daftarPath = <String>{
      foto.pathFoto,
      if (foto.pathPermanen != null) foto.pathPermanen!,
    };

    for (final path in daftarPath) {
      if (path.isEmpty) continue;
      final berkas = File(path);
      if (await berkas.exists()) {
        await berkas.delete();
      }
    }

    await muat();
  }

  Future<void> hapusBerkasDariPath(String path) async {
    if (path.isEmpty) return;

    final cocok = _daftar.where(
      (item) => item.pathPermanen == path || item.pathFoto == path,
    );

    if (cocok.isNotEmpty) {
      await hapus(cocok.first);
      return;
    }

    final berkas = File(path);
    if (await berkas.exists()) {
      await berkas.delete();
    }
    await muat();
  }

  Future<List<File>> daftarBerkas() async {
    final setPath = <String>{};

    for (final foto in _daftar) {
      if (foto.pathPermanen != null && foto.pathPermanen!.isNotEmpty) {
        setPath.add(foto.pathPermanen!);
      } else if (foto.pathFoto.isNotEmpty) {
        setPath.add(foto.pathFoto);
      }
    }

    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/dokumentasi');
    if (await folder.exists()) {
      await for (final entity in folder.list()) {
        if (entity is File) {
          setPath.add(entity.path);
        }
      }
    }

    final files = <File>[];
    for (final path in setPath) {
      final file = File(path);
      if (await file.exists()) {
        files.add(file);
      }
    }

    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files;
  }

  Future<bool> ambilDanSimpanFoto({required bool dariKamera}) async {
    _memuat = true;
    _pesanError = null;
    notifyListeners();

    try {
      final XFile? picked = await _picker.pickImage(
        source: dariKamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );

      if (picked == null) {
        _pesanError = 'Pengambilan foto dibatalkan.';
        return false;
      }

      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/dokumentasi');
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }

      final sekarang = DateTime.now();
      final ekstensi = picked.path.contains('.')
          ? picked.path.substring(picked.path.lastIndexOf('.'))
          : '.jpg';
      final namaFile = 'foto_${sekarang.millisecondsSinceEpoch}$ekstensi';
      final tujuanPath = '${folder.path}/$namaFile';

      final filePermanen = await File(picked.path).copy(tujuanPath);

      final fotoBaru = FotoDokumentasi(
        id: sekarang.microsecondsSinceEpoch.toString(),
        pathFoto: picked.path,
        pathPermanen: filePermanen.path,
        judul: 'Dokumentasi ${sekarang.day}/${sekarang.month}/${sekarang.year}',
        keterangan: '',
        waktuAmbil: sekarang,
      );

      await _repository.insert(fotoBaru);
      await muat();
      return true;
    } catch (e) {
      _pesanError = 'Gagal menyimpan foto: $e';
      return false;
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  Future<void> cari(String kataKunci) async {
    _daftar = kataKunci.trim().isEmpty
        ? await _repository.getAll()
        : await _repository.search(kataKunci.trim());
    notifyListeners();
  }

  Future<void> urutkan({required bool terbaruDulu}) async {
    _daftar = await _repository.getAllTerurut(terbaruDulu: terbaruDulu);
    notifyListeners();
  }

  Future<void> imporDataContoh() async {
    final sekarang = DateTime.now();
    await _repository.insertBatch([
      FotoDokumentasi(
        id: 'contoh-1',
        pathFoto: '',
        pathPermanen: null,
        judul: 'Contoh: Gerbang Kampus',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang,
      ),
      FotoDokumentasi(
        id: 'contoh-2',
        pathFoto: '',
        pathPermanen: null,
        judul: 'Contoh: Ruang Praktikum',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang.subtract(const Duration(minutes: 5)),
      ),
    ]);
    await muat();
  }
}