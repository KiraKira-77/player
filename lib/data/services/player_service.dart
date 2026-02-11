import 'package:media_kit/media_kit.dart';
import 'package:player/core/constants.dart';
import 'package:player/data/database/app_database.dart';

enum PlayMode { sequential, loop, loopOne, shuffle }

/// 播放器核心服务 — 封装 media_kit Player
class PlayerService {
  PlayerService._();
  static final PlayerService instance = PlayerService._();

  late final Player _player;
  Player get player => _player;

  final List<String> _playlist = [];
  List<String> get playlist => List.unmodifiable(_playlist);

  int _currentIndex = -1;
  int get currentIndex => _currentIndex;

  PlayMode _playMode = PlayMode.sequential;
  PlayMode get playMode => _playMode;

  int? _currentMediaId;

  bool _initialized = false;

  /// 初始化播放器
  Future<void> initialize() async {
    if (_initialized) return;
    _player = Player();
    _initialized = true;

    // 监听播放完成，自动播下一个
    _player.stream.completed.listen((completed) {
      if (completed) _onPlaybackCompleted();
    });
  }

  /// 打开并播放一个文件
  Future<void> open(String filePath, {int? mediaId, int startPosition = 0}) async {
    _currentMediaId = mediaId;
    await _player.open(Media(filePath));
    if (startPosition > 0) {
      // 等待播放器就绪后跳转
      await Future.delayed(const Duration(milliseconds: 300));
      await _player.seek(Duration(milliseconds: startPosition));
    }
  }

  /// 设置播放列表并播放指定索引
  Future<void> openPlaylist(List<String> files, {int startIndex = 0}) async {
    _playlist.clear();
    _playlist.addAll(files);
    _currentIndex = startIndex;
    if (files.isNotEmpty && startIndex < files.length) {
      await open(files[startIndex]);
    }
  }

  /// 播放/暂停切换
  Future<void> playOrPause() async {
    await _player.playOrPause();
  }

  /// 停止
  Future<void> stop() async {
    await _saveProgress();
    await _player.stop();
  }

  /// 跳转到指定位置
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  /// 快进
  Future<void> seekForward({int seconds = kSeekSeconds}) async {
    final current = _player.state.position;
    final target = current + Duration(seconds: seconds);
    final duration = _player.state.duration;
    await seek(target > duration ? duration : target);
  }

  /// 快退
  Future<void> seekBackward({int seconds = kSeekSeconds}) async {
    final current = _player.state.position;
    final target = current - Duration(seconds: seconds);
    await seek(target.isNegative ? Duration.zero : target);
  }

  /// 设置音量 (0.0 ~ 1.0)
  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0) * 100);
  }

  /// 调整音量
  Future<void> adjustVolume(double delta) async {
    final current = _player.state.volume / 100;
    await setVolume(current + delta);
  }

  /// 设置倍速
  Future<void> setSpeed(double speed) async {
    await _player.setRate(speed);
  }

  /// 切换播放模式
  void togglePlayMode() {
    const modes = PlayMode.values;
    final nextIndex = (modes.indexOf(_playMode) + 1) % modes.length;
    _playMode = modes[nextIndex];
  }

  /// 播放下一个
  Future<void> next() async {
    if (_playlist.isEmpty) return;
    await _saveProgress();
    switch (_playMode) {
      case PlayMode.shuffle:
        _currentIndex = (DateTime.now().millisecondsSinceEpoch % _playlist.length);
        break;
      case PlayMode.loopOne:
        // 保持当前索引
        break;
      default:
        _currentIndex = (_currentIndex + 1) % _playlist.length;
    }
    await open(_playlist[_currentIndex]);
  }

  /// 播放上一个
  Future<void> previous() async {
    if (_playlist.isEmpty) return;
    await _saveProgress();
    _currentIndex = (_currentIndex - 1 + _playlist.length) % _playlist.length;
    await open(_playlist[_currentIndex]);
  }

  /// 保存播放进度到数据库
  Future<void> _saveProgress() async {
    if (_currentMediaId == null) return;
    final position = _player.state.position.inMilliseconds;
    if (position > 0) {
      await AppDatabase.instance.updateLastPosition(_currentMediaId!, position);
    }
  }

  /// 播放完成回调
  void _onPlaybackCompleted() {
    _saveProgress();
    switch (_playMode) {
      case PlayMode.sequential:
        if (_currentIndex < _playlist.length - 1) next();
        break;
      case PlayMode.loop:
      case PlayMode.shuffle:
        next();
        break;
      case PlayMode.loopOne:
        open(_playlist[_currentIndex]);
        break;
    }
  }

  /// 释放资源
  Future<void> dispose() async {
    await _saveProgress();
    await _player.dispose();
  }
}
