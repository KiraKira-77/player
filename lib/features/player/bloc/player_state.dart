import 'package:equatable/equatable.dart';

/// 播放器状态
class PlayerState extends Equatable {
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final double volume; // 0.0 ~ 1.0
  final double speed;
  final String? currentFilePath;
  final String? currentTitle;
  final int? currentMediaId;
  final List<String> playlist;
  final int currentIndex;

  const PlayerState({
    this.isPlaying = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1.0,
    this.speed = 1.0,
    this.currentFilePath,
    this.currentTitle,
    this.currentMediaId,
    this.playlist = const [],
    this.currentIndex = -1,
  });

  PlayerState copyWith({
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    double? volume,
    double? speed,
    String? currentFilePath,
    String? currentTitle,
    int? currentMediaId,
    List<String>? playlist,
    int? currentIndex,
  }) {
    return PlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      volume: volume ?? this.volume,
      speed: speed ?? this.speed,
      currentFilePath: currentFilePath ?? this.currentFilePath,
      currentTitle: currentTitle ?? this.currentTitle,
      currentMediaId: currentMediaId ?? this.currentMediaId,
      playlist: playlist ?? this.playlist,
      currentIndex: currentIndex ?? this.currentIndex,
    );
  }

  /// 格式化时长显示
  String get positionText => _formatDuration(position);
  String get durationText => _formatDuration(duration);

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  /// 进度百分比 (0.0 ~ 1.0)
  double get progress =>
      duration.inMilliseconds > 0
          ? position.inMilliseconds / duration.inMilliseconds
          : 0.0;

  @override
  List<Object?> get props => [
    isPlaying, isBuffering, position, duration,
    volume, speed, currentFilePath, currentTitle,
    currentMediaId, playlist, currentIndex,
  ];
}
