import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:player/data/services/player_service.dart';
import 'player_event.dart';
import 'player_state.dart';

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  final PlayerService _playerService;
  final List<StreamSubscription> _subscriptions = [];

  PlayerBloc({PlayerService? playerService})
      : _playerService = playerService ?? PlayerService.instance,
        super(const PlayerState()) {
    on<PlayerOpenFile>(_onOpenFile);
    on<PlayerPlayPause>(_onPlayPause);
    on<PlayerStop>(_onStop);
    on<PlayerSeek>(_onSeek);
    on<PlayerSeekForward>(_onSeekForward);
    on<PlayerSeekBackward>(_onSeekBackward);
    on<PlayerSetVolume>(_onSetVolume);
    on<PlayerSetSpeed>(_onSetSpeed);
    on<PlayerNext>(_onNext);
    on<PlayerPrevious>(_onPrevious);
    on<PlayerPositionChanged>(_onPositionChanged);
    on<PlayerDurationChanged>(_onDurationChanged);
    on<PlayerPlayingChanged>(_onPlayingChanged);
    on<PlayerBufferingChanged>(_onBufferingChanged);

    _initStreams();
  }

  void _initStreams() {
    final player = _playerService.player;

    _subscriptions.add(
      player.stream.position.listen(
        (p) => add(PlayerPositionChanged(p)),
      ),
    );
    _subscriptions.add(
      player.stream.duration.listen(
        (d) => add(PlayerDurationChanged(d)),
      ),
    );
    _subscriptions.add(
      player.stream.playing.listen(
        (playing) => add(PlayerPlayingChanged(playing)),
      ),
    );
    _subscriptions.add(
      player.stream.buffering.listen(
        (buffering) => add(PlayerBufferingChanged(buffering)),
      ),
    );
  }

  Future<void> _onOpenFile(
    PlayerOpenFile event, Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(
      currentFilePath: event.filePath,
      currentTitle: event.title ?? _extractTitle(event.filePath),
      currentMediaId: event.mediaId,
      isPlaying: true,
    ));
    await _playerService.open(
      event.filePath,
      mediaId: event.mediaId,
      startPosition: event.startPosition,
    );
  }

  Future<void> _onPlayPause(
    PlayerPlayPause event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.playOrPause();
  }

  Future<void> _onStop(
    PlayerStop event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.stop();
    emit(const PlayerState());
  }

  Future<void> _onSeek(
    PlayerSeek event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.seek(event.position);
  }

  Future<void> _onSeekForward(
    PlayerSeekForward event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.seekForward(seconds: event.seconds);
  }

  Future<void> _onSeekBackward(
    PlayerSeekBackward event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.seekBackward(seconds: event.seconds);
  }

  Future<void> _onSetVolume(
    PlayerSetVolume event, Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(volume: event.volume.clamp(0.0, 1.0)));
    await _playerService.setVolume(event.volume);
  }

  Future<void> _onSetSpeed(
    PlayerSetSpeed event, Emitter<PlayerState> emit,
  ) async {
    emit(state.copyWith(speed: event.speed));
    await _playerService.setSpeed(event.speed);
  }

  Future<void> _onNext(
    PlayerNext event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.next();
  }

  Future<void> _onPrevious(
    PlayerPrevious event, Emitter<PlayerState> emit,
  ) async {
    await _playerService.previous();
  }

  void _onPositionChanged(
    PlayerPositionChanged event, Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(position: event.position));
  }

  void _onDurationChanged(
    PlayerDurationChanged event, Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(duration: event.duration));
  }

  void _onPlayingChanged(
    PlayerPlayingChanged event, Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(isPlaying: event.isPlaying));
  }

  void _onBufferingChanged(
    PlayerBufferingChanged event, Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(isBuffering: event.isBuffering));
  }

  String _extractTitle(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dotIndex = name.lastIndexOf('.');
    return dotIndex > 0 ? name.substring(0, dotIndex) : name;
  }

  @override
  Future<void> close() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    return super.close();
  }
}
