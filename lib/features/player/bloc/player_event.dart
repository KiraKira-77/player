import 'package:equatable/equatable.dart';

abstract class PlayerEvent extends Equatable {
  const PlayerEvent();

  @override
  List<Object?> get props => [];
}

/// 打开单个文件播放
class PlayerOpenFile extends PlayerEvent {
  final String filePath;
  final String? title;
  final int? mediaId;
  final int startPosition;

  const PlayerOpenFile({
    required this.filePath,
    this.title,
    this.mediaId,
    this.startPosition = 0,
  });

  @override
  List<Object?> get props => [filePath, title, mediaId, startPosition];
}

/// 播放/暂停
class PlayerPlayPause extends PlayerEvent {}

/// 停止
class PlayerStop extends PlayerEvent {}

/// 跳转
class PlayerSeek extends PlayerEvent {
  final Duration position;
  const PlayerSeek(this.position);

  @override
  List<Object?> get props => [position];
}

/// 快进
class PlayerSeekForward extends PlayerEvent {
  final int seconds;
  const PlayerSeekForward({this.seconds = 5});
}

/// 快退
class PlayerSeekBackward extends PlayerEvent {
  final int seconds;
  const PlayerSeekBackward({this.seconds = 5});
}

/// 设置音量
class PlayerSetVolume extends PlayerEvent {
  final double volume;
  const PlayerSetVolume(this.volume);
}

/// 设置倍速
class PlayerSetSpeed extends PlayerEvent {
  final double speed;
  const PlayerSetSpeed(this.speed);
}

/// 下一个
class PlayerNext extends PlayerEvent {}

/// 上一个
class PlayerPrevious extends PlayerEvent {}

/// 内部位置更新（来自 stream）
class PlayerPositionChanged extends PlayerEvent {
  final Duration position;
  const PlayerPositionChanged(this.position);
}

/// 内部时长更新
class PlayerDurationChanged extends PlayerEvent {
  final Duration duration;
  const PlayerDurationChanged(this.duration);
}

/// 内部播放状态更新
class PlayerPlayingChanged extends PlayerEvent {
  final bool isPlaying;
  const PlayerPlayingChanged(this.isPlaying);
}

/// 内部缓冲状态更新
class PlayerBufferingChanged extends PlayerEvent {
  final bool isBuffering;
  const PlayerBufferingChanged(this.isBuffering);
}
