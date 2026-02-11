import 'package:equatable/equatable.dart';
import 'download_event.dart';

/// 下载模块状态
enum DownloadStatus { initial, loading, ready, error }

class DownloadState extends Equatable {
  final DownloadStatus status;
  final List<DownloadTaskInfo> tasks;
  final int globalDownloadSpeed;
  final int globalUploadSpeed;
  final String? errorMessage;
  final bool aria2Available;

  const DownloadState({
    this.status = DownloadStatus.initial,
    this.tasks = const [],
    this.globalDownloadSpeed = 0,
    this.globalUploadSpeed = 0,
    this.errorMessage,
    this.aria2Available = false,
  });

  /// 活动任务
  List<DownloadTaskInfo> get activeTasks =>
      tasks.where((t) => t.status == 'active').toList();

  /// 等待中
  List<DownloadTaskInfo> get waitingTasks =>
      tasks.where((t) => t.status == 'waiting' || t.status == 'paused').toList();

  /// 已完成
  List<DownloadTaskInfo> get completedTasks =>
      tasks.where((t) => t.status == 'complete').toList();

  /// 出错
  List<DownloadTaskInfo> get errorTasks =>
      tasks.where((t) => t.status == 'error').toList();

  DownloadState copyWith({
    DownloadStatus? status,
    List<DownloadTaskInfo>? tasks,
    int? globalDownloadSpeed,
    int? globalUploadSpeed,
    String? errorMessage,
    bool? aria2Available,
  }) {
    return DownloadState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      globalDownloadSpeed: globalDownloadSpeed ?? this.globalDownloadSpeed,
      globalUploadSpeed: globalUploadSpeed ?? this.globalUploadSpeed,
      errorMessage: errorMessage ?? this.errorMessage,
      aria2Available: aria2Available ?? this.aria2Available,
    );
  }

  @override
  List<Object?> get props => [
        status,
        tasks,
        globalDownloadSpeed,
        globalUploadSpeed,
        errorMessage,
        aria2Available,
      ];
}
