import 'dart:io';
import 'package:player/core/constants.dart';
import 'package:player/data/database/app_database.dart';

/// 媒体库服务 — 文件扫描、元数据管理
class LibraryService {
  LibraryService._();
  static final LibraryService instance = LibraryService._();

  final _db = AppDatabase.instance;

  /// 扫描指定文件夹中的视频文件并入库
  Future<int> scanFolder(String folderPath) async {
    final dir = Directory(folderPath);
    if (!await dir.exists()) return 0;

    int count = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        final ext = entity.path.split('.').last.toLowerCase();
        if (kVideoExtensions.contains(ext)) {
          final stat = await entity.stat();
          final fileName = entity.path.split(Platform.pathSeparator).last;
          final title = fileName.contains('.')
              ? fileName.substring(0, fileName.lastIndexOf('.'))
              : fileName;

          await _db.insertMedia(MediaFilesCompanion.insert(
            path: entity.path,
            title: title,
            fileSize: stat.size,
            format: ext,
          ));
          count++;
        }
      }
    }
    return count;
  }

  /// 扫描所有已注册的监视文件夹
  Future<int> scanAllWatchFolders() async {
    final folders = await _db.getAllWatchFolders();
    int total = 0;
    for (final folder in folders) {
      total += await scanFolder(folder.path);
    }
    return total;
  }

  /// 添加监视文件夹
  Future<void> addWatchFolder(String path) async {
    await _db.insertWatchFolder(path);
    await scanFolder(path);
  }

  /// 删除监视文件夹
  Future<void> removeWatchFolder(int id) async {
    await _db.deleteWatchFolder(id);
  }

  /// 获取所有媒体文件
  Stream<List<MediaFile>> watchAllMedia() => _db.watchAllMedia();

  /// 获取所有监视文件夹
  Stream<List<WatchFolder>> watchAllWatchFolders() =>
      _db.watchAllWatchFolders();

  /// 删除媒体记录
  Future<void> removeMedia(int id) async {
    await _db.deleteMedia(id);
  }
}
