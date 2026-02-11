import 'package:equatable/equatable.dart';

/// 下载事件
abstract class DownloadEvent extends Equatable {
  const DownloadEvent();
  @override
  List<Object?> get props => [];
}

/// 初始化下载服务
class DownloadInitialize extends DownloadEvent {}

/// 添加磁力链接
class DownloadAddMagnet extends DownloadEvent {
  final String magnetUri;
  const DownloadAddMagnet(this.magnetUri);
  @override
  List<Object?> get props => [magnetUri];
}

/// 添加种子文件
class DownloadAddTorrent extends DownloadEvent {
  final String filePath;
  const DownloadAddTorrent(this.filePath);
  @override
  List<Object?> get props => [filePath];
}

/// 添加 URL 下载
class DownloadAddUrl extends DownloadEvent {
  final String url;
  const DownloadAddUrl(this.url);
  @override
  List<Object?> get props => [url];
}

/// 暂停任务
class DownloadPause extends DownloadEvent {
  final String gid;
  const DownloadPause(this.gid);
  @override
  List<Object?> get props => [gid];
}

/// 恢复任务
class DownloadResume extends DownloadEvent {
  final String gid;
  const DownloadResume(this.gid);
  @override
  List<Object?> get props => [gid];
}

/// 删除任务
class DownloadRemove extends DownloadEvent {
  final String gid;
  const DownloadRemove(this.gid);
  @override
  List<Object?> get props => [gid];
}

/// 边下边播
class DownloadPlayWhileDownloading extends DownloadEvent {
  final String gid;
  const DownloadPlayWhileDownloading(this.gid);
  @override
  List<Object?> get props => [gid];
}

/// 状态更新（内部事件）
class DownloadStatusUpdated extends DownloadEvent {
  final DownloadSnapshotData snapshot;
  const DownloadStatusUpdated(this.snapshot);
  @override
  List<Object?> get props => [snapshot];
}

/// 独立的快照数据类（避免直接依赖 service 模型）
class DownloadSnapshotData extends Equatable {
  final List<DownloadTaskInfo> tasks;
  final int globalDownloadSpeed;
  final int globalUploadSpeed;

  const DownloadSnapshotData({
    this.tasks = const [],
    this.globalDownloadSpeed = 0,
    this.globalUploadSpeed = 0,
  });

  @override
  List<Object?> get props => [tasks, globalDownloadSpeed, globalUploadSpeed];
}

class DownloadTaskInfo extends Equatable {
  final String gid;
  final String name;
  final String status;
  final int totalLength;
  final int completedLength;
  final int downloadSpeed;
  final int uploadSpeed;
  final double progress;
  final String? filePath;

  const DownloadTaskInfo({
    required this.gid,
    required this.name,
    required this.status,
    required this.totalLength,
    required this.completedLength,
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.progress,
    this.filePath,
  });

  @override
  List<Object?> get props => [gid, status, completedLength, downloadSpeed];
}
