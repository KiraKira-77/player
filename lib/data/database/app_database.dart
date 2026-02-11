import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ── 媒体文件表 ──────────────────────────────────────
class MediaFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  TextColumn get title => text()();
  IntColumn get duration => integer().nullable()();
  IntColumn get fileSize => integer()();
  TextColumn get format => text()();
  IntColumn get lastPosition => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayed => dateTime().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get thumbnailPath => text().nullable()();
}

// ── 播放列表表 ──────────────────────────────────────
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ── 播放列表关联表 ──────────────────────────────────
class PlaylistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId => integer().references(Playlists, #id)();
  IntColumn get mediaId => integer().references(MediaFiles, #id)();
  IntColumn get sortOrder => integer()();
}

// ── 监视文件夹表 ──────────────────────────────────
class WatchFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

// ── 播放历史表 ──────────────────────────────────────
class PlayHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get path => text()();           // 本地路径或 URL
  TextColumn get source => text()();         // local / url / magnet
  IntColumn get duration => integer().nullable()();
  IntColumn get lastPosition => integer().withDefault(const Constant(0))();
  DateTimeColumn get playedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get thumbnailPath => text().nullable()();
}

// ── 收藏表 ──────────────────────────────────────────
class Favorites extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get path => text().unique()();   // 本地路径或 URL 或磁力链接
  TextColumn get source => text()();          // local / url / magnet / search
  IntColumn get fileSize => integer().nullable()();
  TextColumn get format => text().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [
  MediaFiles, Playlists, PlaylistItems, WatchFolders,
  PlayHistories, Favorites,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase._() : super(_openConnection());

  static AppDatabase? _instance;
  static AppDatabase get instance => _instance ??= AppDatabase._();

  @override
  int get schemaVersion => 2;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'kira_player',
      native: const DriftNativeOptions(shareAcrossIsolates: true),
    );
  }

  // ── MediaFiles CRUD ──

  Future<List<MediaFile>> getAllMedia() => select(mediaFiles).get();

  Stream<List<MediaFile>> watchAllMedia() => select(mediaFiles).watch();

  Future<MediaFile?> getMediaByPath(String path) =>
      (select(mediaFiles)..where((m) => m.path.equals(path)))
          .getSingleOrNull();

  Future<int> insertMedia(MediaFilesCompanion entry) =>
      into(mediaFiles).insert(entry, mode: InsertMode.insertOrIgnore);

  Future<bool> updateMedia(MediaFilesCompanion entry) =>
      update(mediaFiles).replace(entry as MediaFile);

  Future<void> updateLastPosition(int id, int position) =>
      (update(mediaFiles)..where((m) => m.id.equals(id))).write(
        MediaFilesCompanion(
          lastPosition: Value(position),
          lastPlayed: Value(DateTime.now()),
        ),
      );

  Future<int> deleteMedia(int id) =>
      (delete(mediaFiles)..where((m) => m.id.equals(id))).go();

  // ── WatchFolders CRUD ──

  Future<List<WatchFolder>> getAllWatchFolders() =>
      select(watchFolders).get();

  Stream<List<WatchFolder>> watchAllWatchFolders() =>
      select(watchFolders).watch();

  Future<int> insertWatchFolder(String path) =>
      into(watchFolders).insert(
        WatchFoldersCompanion.insert(path: path),
        mode: InsertMode.insertOrIgnore,
      );

  Future<int> deleteWatchFolder(int id) =>
      (delete(watchFolders)..where((f) => f.id.equals(id))).go();

  // ── Playlists CRUD ──

  Future<List<Playlist>> getAllPlaylists() => select(playlists).get();

  Stream<List<Playlist>> watchAllPlaylists() => select(playlists).watch();

  Future<int> insertPlaylist(String name) =>
      into(playlists).insert(
        PlaylistsCompanion.insert(name: name),
      );

  Future<int> deletePlaylist(int id) =>
      (delete(playlists)..where((p) => p.id.equals(id))).go();

  // ── PlayHistories CRUD ──

  Stream<List<PlayHistory>> watchAllHistory() =>
      (select(playHistories)
            ..orderBy([(h) => OrderingTerm.desc(h.playedAt)])
            ..limit(100))
          .watch();

  Future<List<PlayHistory>> getRecentHistory({int limit = 20}) =>
      (select(playHistories)
            ..orderBy([(h) => OrderingTerm.desc(h.playedAt)])
            ..limit(limit))
          .get();

  Future<int> insertHistory(PlayHistoriesCompanion entry) =>
      into(playHistories).insert(entry);

  Future<void> updateHistoryPosition(int id, int position) =>
      (update(playHistories)..where((h) => h.id.equals(id))).write(
        PlayHistoriesCompanion(lastPosition: Value(position)),
      );

  Future<int> deleteHistory(int id) =>
      (delete(playHistories)..where((h) => h.id.equals(id))).go();

  Future<int> clearAllHistory() => delete(playHistories).go();

  // ── Favorites CRUD ──

  Stream<List<Favorite>> watchAllFavorites() =>
      (select(favorites)..orderBy([(f) => OrderingTerm.desc(f.addedAt)]))
          .watch();

  Future<List<Favorite>> getAllFavorites() => select(favorites).get();

  Future<Favorite?> getFavoriteByPath(String path) =>
      (select(favorites)..where((f) => f.path.equals(path)))
          .getSingleOrNull();

  Future<int> insertFavorite(FavoritesCompanion entry) =>
      into(favorites).insert(entry, mode: InsertMode.insertOrIgnore);

  Future<int> deleteFavorite(int id) =>
      (delete(favorites)..where((f) => f.id.equals(id))).go();

  Future<int> deleteFavoriteByPath(String path) =>
      (delete(favorites)..where((f) => f.path.equals(path))).go();
}
