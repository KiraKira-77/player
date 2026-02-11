import 'package:drift/drift.dart';
import 'package:player/data/database/app_database.dart';

/// 历史与收藏服务
class HistoryService {
  HistoryService._();
  static final HistoryService instance = HistoryService._();

  final _db = AppDatabase.instance;

  // ── 播放历史 ──────────────────────────────────────

  /// 记录一次播放
  Future<void> addHistory({
    required String title,
    required String path,
    required String source, // local / url / magnet
    int? duration,
  }) async {
    await _db.insertHistory(PlayHistoriesCompanion.insert(
      title: title,
      path: path,
      source: source,
    ));
  }

  /// 观察历史记录
  Stream<List<PlayHistory>> watchAllHistory() => _db.watchAllHistory();

  /// 最近播放
  Future<List<PlayHistory>> getRecentHistory({int limit = 20}) =>
      _db.getRecentHistory(limit: limit);

  /// 更新播放位置
  Future<void> updatePosition(int id, int position) =>
      _db.updateHistoryPosition(id, position);

  /// 删除单条历史
  Future<void> deleteHistory(int id) async {
    await _db.deleteHistory(id);
  }

  /// 清空历史
  Future<void> clearAllHistory() async {
    await _db.clearAllHistory();
  }

  // ── 收藏 ──────────────────────────────────────────

  /// 添加收藏
  Future<void> addFavorite({
    required String title,
    required String path,
    required String source,
    int? fileSize,
    String? format,
  }) async {
    await _db.insertFavorite(FavoritesCompanion.insert(
      title: title,
      path: path,
      source: source,
      fileSize: Value(fileSize),
      format: Value(format),
    ));
  }

  /// 观察收藏列表
  Stream<List<Favorite>> watchAllFavorites() => _db.watchAllFavorites();

  /// 检查是否已收藏
  Future<bool> isFavorited(String path) async {
    final fav = await _db.getFavoriteByPath(path);
    return fav != null;
  }

  /// 切换收藏状态
  Future<bool> toggleFavorite({
    required String title,
    required String path,
    required String source,
    int? fileSize,
    String? format,
  }) async {
    final existing = await _db.getFavoriteByPath(path);
    if (existing != null) {
      await _db.deleteFavorite(existing.id);
      return false; // 取消收藏
    } else {
      await addFavorite(
        title: title,
        path: path,
        source: source,
        fileSize: fileSize,
        format: format,
      );
      return true; // 已收藏
    }
  }

  /// 删除收藏
  Future<void> deleteFavorite(int id) async {
    await _db.deleteFavorite(id);
  }
}
