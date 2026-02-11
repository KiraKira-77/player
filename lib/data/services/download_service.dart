import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:player/data/services/aria2_client.dart';

/// 下载服务 — 管理 aria2c 进程生命周期和下载任务
///
/// 负责：
/// 1. 启动/停止 aria2c 后台进程
/// 2. 通过 [Aria2Client] 管理下载任务
/// 3. 定时轮询下载状态
/// 4. 提供边下边播的文件路径和进度信息
class DownloadService {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  static const int _rpcPort = 6800;
  static const String _rpcSecret = 'kira_player_secret';

  Process? _aria2Process;
  Aria2Client? _client;
  Timer? _pollTimer;
  bool _initialized = false;

  /// 下载目录
  String _downloadDir = '';

  /// 全局下载状态更新流
  final _statusController = StreamController<DownloadSnapshot>.broadcast();
  Stream<DownloadSnapshot> get statusStream => _statusController.stream;

  /// 单任务更新流
  final _taskController =
      StreamController<Aria2TaskStatus>.broadcast();
  Stream<Aria2TaskStatus> get taskStream => _taskController.stream;

  Aria2Client get client {
    assert(_client != null, 'DownloadService not initialized');
    return _client!;
  }

  bool get isRunning => _initialized && _aria2Process != null;

  /// 初始化并启动 aria2c
  Future<void> initialize({String? downloadDir}) async {
    if (_initialized) return;

    // 默认下载到用户 Downloads 文件夹
    _downloadDir = downloadDir ??
        '${Platform.environment['USERPROFILE']}\\Downloads\\KiraPlayer';

    // 确保下载目录存在
    await Directory(_downloadDir).create(recursive: true);

    await _startAria2();
    _initialized = true;

    // 启动状态轮询（每秒）
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _pollStatus(),
    );
  }

  /// 启动 aria2c 进程
  Future<void> _startAria2() async {
    // 先尝试连接已有的 aria2c 实例
    _client = Aria2Client(
      port: _rpcPort,
      secret: _rpcSecret,
    );

    try {
      await _client!.getVersion();
      debugPrint('[DownloadService] Connected to existing aria2c');
      return;
    } catch (_) {
      // 没有运行的 aria2c，启动新实例
    }

    // 检查 aria2c 是否在 PATH 上
    final aria2Path = await _findAria2();
    if (aria2Path == null) {
      debugPrint('[DownloadService] aria2c not found! '
          'Please install aria2c and add it to PATH.');
      _initialized = true; // 标记 initialized 但不可用
      return;
    }

    final args = [
      '--enable-rpc',
      '--rpc-listen-port=$_rpcPort',
      '--rpc-secret=$_rpcSecret',
      '--rpc-allow-origin-all=true',
      '--dir=$_downloadDir',
      '--continue=true',
      '--max-concurrent-downloads=5',
      '--max-connection-per-server=16',
      '--split=16',
      '--min-split-size=1M',
      // BT 相关
      '--enable-dht=true',
      '--enable-dht6=true',
      '--bt-enable-lpd=true',
      '--enable-peer-exchange=true',
      '--bt-max-peers=128',
      '--seed-ratio=0',
      '--seed-time=0',
      // 顺序下载（边下边播关键）
      '--bt-prioritize-piece=head=32M',
      '--bt-request-peer-speed-limit=10M',
      // 其他
      '--allow-overwrite=true',
      '--auto-file-renaming=false',
      '--console-log-level=warn',
    ];

    _aria2Process = await Process.start(aria2Path, args);

    _aria2Process!.stdout
        .transform(utf8.decoder)
        .listen((data) => debugPrint('[aria2c] $data'));
    _aria2Process!.stderr
        .transform(utf8.decoder)
        .listen((data) => debugPrint('[aria2c ERR] $data'));

    // 等待 aria2c 启动就绪
    for (int i = 0; i < 20; i++) {
      await Future.delayed(const Duration(milliseconds: 250));
      try {
        final version = await _client!.getVersion();
        debugPrint('[DownloadService] aria2c $version started');
        return;
      } catch (_) {
        // 还没准备好，继续等
      }
    }
    debugPrint('[DownloadService] aria2c failed to start in time');
  }

  /// 查找 aria2c 可执行文件
  Future<String?> _findAria2() async {
    // 1. 检查应用目录
    final appDir = File(Platform.resolvedExecutable).parent.path;
    final localAria2 = File('$appDir\\aria2c.exe');
    if (await localAria2.exists()) return localAria2.path;

    // 2. 检查 PATH
    try {
      final result = await Process.run('where', ['aria2c']);
      if (result.exitCode == 0) {
        final path = (result.stdout as String).trim().split('\n').first.trim();
        if (path.isNotEmpty) return path;
      }
    } catch (_) {}

    return null;
  }

  /// 轮询下载状态
  Future<void> _pollStatus() async {
    if (_client == null) return;

    try {
      final active = await _client!.tellActive();
      final waiting = await _client!.tellWaiting(0, 100);
      final stopped = await _client!.tellStopped(0, 20);
      final globalStat = await _client!.getGlobalStat();

      final snapshot = DownloadSnapshot(
        active: active,
        waiting: waiting,
        stopped: stopped,
        globalStat: globalStat,
      );

      _statusController.add(snapshot);

      // 推送单个任务更新
      for (final task in [...active, ...waiting]) {
        _taskController.add(task);
      }
    } catch (e) {
      debugPrint('[DownloadService] Poll error: $e');
    }
  }

  // ── 下载操作 ────────────────────────────────────────

  /// 添加磁力链接下载
  Future<String> addMagnet(String magnetUri) async {
    return await _client!.addMagnet(
      magnetUri,
      dir: _downloadDir,
      sequentialDownload: true,
    );
  }

  /// 添加种子文件下载
  Future<String> addTorrentFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final base64Torrent = base64Encode(bytes);
    return await _client!.addTorrent(
      base64Torrent,
      dir: _downloadDir,
      sequentialDownload: true,
    );
  }

  /// 添加普通 URL 下载
  Future<String> addUrl(String url) async {
    return await _client!.addUri(
      [url],
      dir: _downloadDir,
    );
  }

  /// 暂停任务
  Future<void> pauseTask(String gid) async {
    await _client!.pause(gid);
  }

  /// 恢复任务
  Future<void> resumeTask(String gid) async {
    await _client!.unpause(gid);
  }

  /// 移除任务
  Future<void> removeTask(String gid) async {
    try {
      await _client!.forceRemove(gid);
    } catch (_) {
      // 已完成或已移除的任务无法 remove
    }
  }

  /// 获取任务状态
  Future<Aria2TaskStatus> getTaskStatus(String gid) async {
    return await _client!.tellStatus(gid);
  }

  /// 设置全局下载速度限制（bytes/s，0=不限速）
  Future<void> setSpeedLimit(int bytesPerSec) async {
    await _client!.changeGlobalOption({
      'max-overall-download-limit': '$bytesPerSec',
    });
  }

  // ── 边下边播支持 ──────────────────────────────────

  /// 获取可播放的文件路径（如果已下载足够数据）
  ///
  /// 返回 null 表示还不能播放
  Future<String?> getPlayableFilePath(String gid,
      {double minProgress = 0.02}) async {
    try {
      final status = await _client!.tellStatus(gid);
      if (status.progress >= minProgress && status.mainFilePath != null) {
        final file = File(status.mainFilePath!);
        if (await file.exists() && await file.length() > 0) {
          return status.mainFilePath;
        }
      }
    } catch (_) {}
    return null;
  }

  /// 清理资源
  Future<void> dispose() async {
    _pollTimer?.cancel();
    try {
      await _client?.shutdown();
    } catch (_) {}
    _client?.dispose();
    _aria2Process?.kill();
    await _statusController.close();
    await _taskController.close();
  }
}

/// 下载快照 — 包含所有任务和全局统计
class DownloadSnapshot {
  final List<Aria2TaskStatus> active;
  final List<Aria2TaskStatus> waiting;
  final List<Aria2TaskStatus> stopped;
  final Aria2GlobalStat globalStat;

  const DownloadSnapshot({
    this.active = const [],
    this.waiting = const [],
    this.stopped = const [],
    required this.globalStat,
  });

  List<Aria2TaskStatus> get all => [...active, ...waiting, ...stopped];

  int get totalTasks => active.length + waiting.length + stopped.length;
}
