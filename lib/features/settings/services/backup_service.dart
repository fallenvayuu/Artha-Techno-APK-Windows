import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';

/// Layanan Backup dan Restore database SQLite lokal.
class BackupService {
  BackupService._();

  static final List<int> _sqliteHeader = utf8.encode('SQLite format 3\u0000');

  /// Membuat salinan file SQLite setelah menyamakan WAL, lalu membuka share sheet.
  static Future<File> createAndShareBackup(AppDatabase db) async {
    await db.flushForBackup();
    final dbFile = await getDatabaseFile();
    if (!await dbFile.exists()) {
      throw StateError('File database tidak ditemukan.');
    }

    final backupName =
        'Backup_ArthaTechno_${AppFormatters.fileStamp()}.sqlite';
    if (PlatformInfo.isWindows) {
      final selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Backup Database SQLite',
        fileName: backupName,
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );
      if (selectedPath == null || selectedPath.isEmpty) {
        throw StateError('Backup dibatalkan.');
      }
      final savedFile = File(selectedPath);
      await dbFile.copy(savedFile.path);
      return savedFile;
    }

    final tempDir = await getTemporaryDirectory();
    final backupFile = File(p.join(tempDir.path, backupName));
    await dbFile.copy(backupFile.path);

    await Share.shareXFiles(
      [XFile(backupFile.path)],
      text: 'Backup Database Servis CV Artha Techno',
    );
    return backupFile;
  }

  /// Membuat backup otomatis database SQLite lokal sebelum impor arsip `.SQL`.
  /// Menyimpan ke subfolder `backups/` di samping database utama.
  static Future<File> createAutoPreImportBackup(AppDatabase db) async {
    await db.flushForBackup();
    final dbFile = await getDatabaseFile();
    if (!await dbFile.exists()) {
      throw StateError('File database lokal tidak ditemukan.');
    }

    final backupsDir = Directory(p.join(dbFile.parent.path, 'backups'));
    if (!await backupsDir.exists()) {
      await backupsDir.create(recursive: true);
    }

    final backupFile = File(
      p.join(
        backupsDir.path,
        'pre_import_arsip_${AppFormatters.fileStamp()}.sqlite',
      ),
    );
    await dbFile.copy(backupFile.path);
    if (!await backupFile.exists() || await backupFile.length() == 0) {
      throw StateError('Gagal membuat backup otomatis sebelum impor.');
    }
    return backupFile;
  }

  /// Memilih file backup `.sqlite` / `.db`, memvalidasi header SQLite,
  /// lalu mengganti file database lokal (pemanggil wajib menutup DB dulu & invalidate provider).
  static Future<String?> pickAndValidateBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;

    final path = result.files.single.path;
    if (path == null) {
      throw StateError('Gagal membaca lokasi file yang dipilih.');
    }

    final file = File(path);
    if (!await file.exists()) {
      throw StateError('File backup tidak ditemukan.');
    }

    final length = await file.length();
    if (length < 100) {
      throw StateError('File yang dipilih terlalu kecil / bukan database SQLite valid.');
    }

    final header = await file.openRead(0, 16).first;
    bool valid = header.length >= 16;
    if (valid) {
      for (int i = 0; i < 16; i++) {
        if (header[i] != _sqliteHeader[i]) {
          valid = false;
          break;
        }
      }
    }
    if (!valid) {
      throw StateError(
        'File bukan database SQLite yang valid (pastikan file berekstensi .sqlite atau .db hasil backup).',
      );
    }

    return path;
  }

  /// Menimpa file database aktif setelah koneksi ditutup.
  static Future<void> replaceDatabaseFile(String sourcePath) async {
    final targetFile = await getDatabaseFile();

    // Hapus file sidecar WAL/SHM lama agar tidak bentrok dengan DB hasil restore.
    for (final suffix in ['-wal', '-shm']) {
      final sidecar = File('${targetFile.path}$suffix');
      if (await sidecar.exists()) {
        await sidecar.delete();
      }
    }

    await File(sourcePath).copy(targetFile.path);
  }
}
