import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

/// aria2c JSON-RPC 2.0 客户端
///
/// 通过 HTTP POST 与 aria2c 的 RPC 端点通信，
/// 支持添加下载、查询状态、全局设置等核心操作。
class Aria2Client {
  final String host;
  final int port;
  final String? secret;
  final http.Client _http;
  int _idCounter = 0;

  Aria2Client({
    this.host = '127.0.0.1',
    this.port = 6800,
    this.secret,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  String get _rpcUrl => 'http://$host:$port/jsonrpc';

  /// 生成 JSON-RPC 请求 ID
  String get _nextId => 'kira_${_idCounter++}_${Random().nextInt(99999)}';

  /// 发送 RPC 请求
  Future<dynamic> _call(String method,
      [List<dynamic> params = const []]) async {
    final effectiveParams = <dynamic>[];
    if (secret != null) {
      effectiveParams.add('token:$secret');
    }
    effectiveParams.addAll(params);

    final body = jsonEncode({
      'jsonrpc': '2.0',
      'id': _nextId,
      'method': method,
      'params': effectiveParams,
    });

    final response = await _http
        .post(
          Uri.parse(_rpcUrl),
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(const Duration(seconds: 10));

    final json = jsonDecode(response.body);
    if (json['error'] != null) {
      throw Aria2RpcError(
        code: json['error']['code'] as int,
        message: json['error']['message'] as String,
      );
    }
    return json['result'];
  }

  // ── 下载操作 ────────────────────────────────────────

  /// 添加 URI 下载（HTTP/FTP/磁力链接）
  Future<String> addUri(
    List<String> uris, {
    String? dir,
    String? out,
    bool sequentialDownload = false,
    Map<String, String>? options,
  }) async {
    final opts = <String, String>{
      if (dir != null) 'dir': dir,
      if (out != null) 'out': out,
      // BT 顺序下载——边下边播的关键
      if (sequentialDownload) 'bt-prioritize-piece': 'head=32M',
      ...?options,
    };
    return await _call('aria2.addUri', [uris, opts]) as String;
  }

  /// 添加种子文件下载
  Future<String> addTorrent(
    String torrentBase64, {
    String? dir,
    bool sequentialDownload = true,
    Map<String, String>? options,
  }) async {
    final opts = <String, String>{
      if (dir != null) 'dir': dir,
      if (sequentialDownload) 'bt-prioritize-piece': 'head=32M',
      ...?options,
    };
    return await _call('aria2.addTorrent', [torrentBase64, <String>[], opts])
        as String;
  }

  /// 添加磁力链接（实际上走 addUri）
  Future<String> addMagnet(
    String magnetUri, {
    String? dir,
    bool sequentialDownload = true,
    Map<String, String>? options,
  }) {
    return addUri(
      [magnetUri],
      dir: dir,
      sequentialDownload: sequentialDownload,
      options: options,
    );
  }

  // ── 任务控制 ────────────────────────────────────────

  /// 暂停任务
  Future<String> pause(String gid) async {
    return await _call('aria2.pause', [gid]) as String;
  }

  /// 强制暂停
  Future<String> forcePause(String gid) async {
    return await _call('aria2.forcePause', [gid]) as String;
  }

  /// 恢复任务
  Future<String> unpause(String gid) async {
    return await _call('aria2.unpause', [gid]) as String;
  }

  /// 移除任务
  Future<String> remove(String gid) async {
    return await _call('aria2.remove', [gid]) as String;
  }

  /// 强制移除
  Future<String> forceRemove(String gid) async {
    return await _call('aria2.forceRemove', [gid]) as String;
  }

  // ── 状态查询 ────────────────────────────────────────

  /// 获取单个任务状态
  Future<Aria2TaskStatus> tellStatus(String gid) async {
    final result = await _call('aria2.tellStatus', [gid]);
    return Aria2TaskStatus.fromJson(result as Map<String, dynamic>);
  }

  /// 获取所有活动任务
  Future<List<Aria2TaskStatus>> tellActive() async {
    final result = await _call('aria2.tellActive');
    return (result as List)
        .map((e) => Aria2TaskStatus.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 获取等待中的任务
  Future<List<Aria2TaskStatus>> tellWaiting(int offset, int num) async {
    final result = await _call('aria2.tellWaiting', [offset, num]);
    return (result as List)
        .map((e) => Aria2TaskStatus.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 获取已完成/已移除的任务
  Future<List<Aria2TaskStatus>> tellStopped(int offset, int num) async {
    final result = await _call('aria2.tellStopped', [offset, num]);
    return (result as List)
        .map((e) => Aria2TaskStatus.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 获取全局统计信息
  Future<Aria2GlobalStat> getGlobalStat() async {
    final result = await _call('aria2.getGlobalStat');
    return Aria2GlobalStat.fromJson(result as Map<String, dynamic>);
  }

  // ── 全局设置 ────────────────────────────────────────

  /// 修改单个任务的选项
  Future<void> changeOption(String gid, Map<String, String> options) async {
    await _call('aria2.changeOption', [gid, options]);
  }

  /// 修改全局选项
  Future<void> changeGlobalOption(Map<String, String> options) async {
    await _call('aria2.changeGlobalOption', [options]);
  }

  /// 获取 aria2 版本
  Future<String> getVersion() async {
    final result = await _call('aria2.getVersion');
    return (result as Map<String, dynamic>)['version'] as String;
  }

  /// 关闭 aria2
  Future<void> shutdown() async {
    await _call('aria2.shutdown');
  }

  void dispose() {
    _http.close();
  }
}

// ── 数据模型 ──────────────────────────────────────────

/// aria2 任务状态
class Aria2TaskStatus {
  final String gid;
  final String status; // active, waiting, paused, error, complete, removed
  final int totalLength;
  final int completedLength;
  final int downloadSpeed;
  final int uploadSpeed;
  final int connections;
  final String? dir;
  final List<Aria2File> files;
  final Aria2BtInfo? bittorrent;
  final String? errorCode;
  final String? errorMessage;

  Aria2TaskStatus({
    required this.gid,
    required this.status,
    required this.totalLength,
    required this.completedLength,
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.connections,
    this.dir,
    this.files = const [],
    this.bittorrent,
    this.errorCode,
    this.errorMessage,
  });

  /// 下载进度 0.0 ~ 1.0
  double get progress =>
      totalLength > 0 ? completedLength / totalLength : 0.0;

  /// 任务名称（BT 名称 或 文件名）
  String get name {
    if (bittorrent?.name != null) return bittorrent!.name!;
    if (files.isNotEmpty) {
      final path = files.first.path;
      if (path.isNotEmpty) return path.split(RegExp(r'[/\\]')).last;
    }
    return gid;
  }

  /// 主文件路径
  String? get mainFilePath {
    if (files.isEmpty) return null;
    // 找到最大的文件
    Aria2File largest = files.first;
    for (final f in files) {
      if (f.length > largest.length) largest = f;
    }
    return largest.path.isNotEmpty ? largest.path : null;
  }

  /// 是否 BT 下载
  bool get isBittorrent => bittorrent != null;

  factory Aria2TaskStatus.fromJson(Map<String, dynamic> json) {
    return Aria2TaskStatus(
      gid: json['gid'] as String,
      status: json['status'] as String,
      totalLength: int.tryParse(json['totalLength'] as String? ?? '0') ?? 0,
      completedLength:
          int.tryParse(json['completedLength'] as String? ?? '0') ?? 0,
      downloadSpeed:
          int.tryParse(json['downloadSpeed'] as String? ?? '0') ?? 0,
      uploadSpeed: int.tryParse(json['uploadSpeed'] as String? ?? '0') ?? 0,
      connections: int.tryParse(json['connections'] as String? ?? '0') ?? 0,
      dir: json['dir'] as String?,
      files: (json['files'] as List<dynamic>?)
              ?.map((e) => Aria2File.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      bittorrent: json['bittorrent'] != null
          ? Aria2BtInfo.fromJson(json['bittorrent'] as Map<String, dynamic>)
          : null,
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }
}

/// aria2 文件信息
class Aria2File {
  final int index;
  final String path;
  final int length;
  final int completedLength;
  final bool selected;

  Aria2File({
    required this.index,
    required this.path,
    required this.length,
    required this.completedLength,
    required this.selected,
  });

  factory Aria2File.fromJson(Map<String, dynamic> json) {
    return Aria2File(
      index: int.tryParse(json['index'] as String? ?? '0') ?? 0,
      path: json['path'] as String? ?? '',
      length: int.tryParse(json['length'] as String? ?? '0') ?? 0,
      completedLength:
          int.tryParse(json['completedLength'] as String? ?? '0') ?? 0,
      selected: json['selected'] == 'true',
    );
  }
}

/// BT 信息
class Aria2BtInfo {
  final String? name;
  final int? numSeeders;

  Aria2BtInfo({this.name, this.numSeeders});

  factory Aria2BtInfo.fromJson(Map<String, dynamic> json) {
    final info = json['info'] as Map<String, dynamic>?;
    return Aria2BtInfo(
      name: info?['name'] as String?,
      numSeeders:
          int.tryParse(json['numSeeders'] as String? ?? '0'),
    );
  }
}

/// 全局统计
class Aria2GlobalStat {
  final int downloadSpeed;
  final int uploadSpeed;
  final int numActive;
  final int numWaiting;
  final int numStopped;

  Aria2GlobalStat({
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.numActive,
    required this.numWaiting,
    required this.numStopped,
  });

  factory Aria2GlobalStat.fromJson(Map<String, dynamic> json) {
    return Aria2GlobalStat(
      downloadSpeed:
          int.tryParse(json['downloadSpeed'] as String? ?? '0') ?? 0,
      uploadSpeed: int.tryParse(json['uploadSpeed'] as String? ?? '0') ?? 0,
      numActive: int.tryParse(json['numActive'] as String? ?? '0') ?? 0,
      numWaiting: int.tryParse(json['numWaiting'] as String? ?? '0') ?? 0,
      numStopped: int.tryParse(json['numStopped'] as String? ?? '0') ?? 0,
    );
  }
}

/// RPC 错误
class Aria2RpcError implements Exception {
  final int code;
  final String message;

  Aria2RpcError({required this.code, required this.message});

  @override
  String toString() => 'Aria2RpcError($code): $message';
}
