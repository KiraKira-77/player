import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:player/data/services/download_service.dart';
import 'download_event.dart';
import 'download_state.dart';

class DownloadBloc extends Bloc<DownloadEvent, DownloadState> {
  final DownloadService _downloadService;
  StreamSubscription? _statusSubscription;

  DownloadBloc({DownloadService? downloadService})
      : _downloadService = downloadService ?? DownloadService.instance,
        super(const DownloadState()) {
    on<DownloadInitialize>(_onInitialize);
    on<DownloadAddMagnet>(_onAddMagnet);
    on<DownloadAddTorrent>(_onAddTorrent);
    on<DownloadAddUrl>(_onAddUrl);
    on<DownloadPause>(_onPause);
    on<DownloadResume>(_onResume);
    on<DownloadRemove>(_onRemove);
    on<DownloadStatusUpdated>(_onStatusUpdated);

    // 启动时自动初始化
    add(DownloadInitialize());
  }

  Future<void> _onInitialize(
    DownloadInitialize event,
    Emitter<DownloadState> emit,
  ) async {
    emit(state.copyWith(status: DownloadStatus.loading));
    try {
      await _downloadService.initialize();

      // 监听状态更新
      _statusSubscription?.cancel();
      _statusSubscription = _downloadService.statusStream.listen(
        (snapshot) {
          add(DownloadStatusUpdated(DownloadSnapshotData(
            tasks: snapshot.all
                .map((t) => DownloadTaskInfo(
                      gid: t.gid,
                      name: t.name,
                      status: t.status,
                      totalLength: t.totalLength,
                      completedLength: t.completedLength,
                      downloadSpeed: t.downloadSpeed,
                      uploadSpeed: t.uploadSpeed,
                      progress: t.progress,
                      filePath: t.mainFilePath,
                    ))
                .toList(),
            globalDownloadSpeed: snapshot.globalStat.downloadSpeed,
            globalUploadSpeed: snapshot.globalStat.uploadSpeed,
          )));
        },
      );

      emit(state.copyWith(
        status: DownloadStatus.ready,
        aria2Available: _downloadService.isRunning,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: DownloadStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onAddMagnet(
    DownloadAddMagnet event,
    Emitter<DownloadState> emit,
  ) async {
    try {
      await _downloadService.addMagnet(event.magnetUri);
    } catch (e) {
      emit(state.copyWith(errorMessage: '添加磁力链接失败: $e'));
    }
  }

  Future<void> _onAddTorrent(
    DownloadAddTorrent event,
    Emitter<DownloadState> emit,
  ) async {
    try {
      await _downloadService.addTorrentFile(event.filePath);
    } catch (e) {
      emit(state.copyWith(errorMessage: '添加种子文件失败: $e'));
    }
  }

  Future<void> _onAddUrl(
    DownloadAddUrl event,
    Emitter<DownloadState> emit,
  ) async {
    try {
      await _downloadService.addUrl(event.url);
    } catch (e) {
      emit(state.copyWith(errorMessage: '添加下载失败: $e'));
    }
  }

  Future<void> _onPause(
    DownloadPause event,
    Emitter<DownloadState> emit,
  ) async {
    await _downloadService.pauseTask(event.gid);
  }

  Future<void> _onResume(
    DownloadResume event,
    Emitter<DownloadState> emit,
  ) async {
    await _downloadService.resumeTask(event.gid);
  }

  Future<void> _onRemove(
    DownloadRemove event,
    Emitter<DownloadState> emit,
  ) async {
    await _downloadService.removeTask(event.gid);
  }

  void _onStatusUpdated(
    DownloadStatusUpdated event,
    Emitter<DownloadState> emit,
  ) {
    emit(state.copyWith(
      tasks: event.snapshot.tasks,
      globalDownloadSpeed: event.snapshot.globalDownloadSpeed,
      globalUploadSpeed: event.snapshot.globalUploadSpeed,
    ));
  }

  @override
  Future<void> close() {
    _statusSubscription?.cancel();
    return super.close();
  }
}
