import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:player/core/constants.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/data/services/player_service.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/player/bloc/player_event.dart';
import 'package:player/features/player/bloc/player_state.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final VideoController _videoController;
  bool _controlsVisible = true;
  final bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _videoController = VideoController(PlayerService.instance.player);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerBloc, PlayerState>(
      builder: (context, state) {
        if (state.currentFilePath == null) {
          return _buildEmptyState();
        }
        return KeyboardListener(
          focusNode: FocusNode()..requestFocus(),
          onKeyEvent: (event) => _handleKeyEvent(event, context),
          child: MouseRegion(
            onHover: (_) => _showControls(),
            child: GestureDetector(
              onTap: _toggleControls,
              onDoubleTap: () => context.read<PlayerBloc>().add(PlayerPlayPause()),
              child: Stack(
                children: [
                  // 视频画面
                  Positioned.fill(
                    child: Container(
                      color: Colors.black,
                      child: Video(
                        controller: _videoController,
                        controls: NoVideoControls,
                      ),
                    ),
                  ),
                  // 控制栏
                  if (_controlsVisible) ...[
                    // 顶部标题栏
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _buildTopBar(state),
                    ),
                    // 底部控制栏
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: _buildBottomControls(context, state),
                    ),
                  ],
                  // 中间播放/暂停指示器
                  if (state.isBuffering)
                    const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primary,
                        strokeWidth: 3,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      color: AppTheme.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.play_circle_outline_rounded,
              size: 80,
              color: AppTheme.onSurfaceDim.withAlpha(80),
            ),
            const SizedBox(height: 16),
            Text(
              '从媒体库选择视频开始播放',
              style: TextStyle(
                color: AppTheme.onSurfaceDim.withAlpha(120),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(PlayerState state) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withAlpha(180),
            Colors.transparent,
          ],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              state.currentTitle ?? '',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(BuildContext context, PlayerState state) {
    final bloc = context.read<PlayerBloc>();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withAlpha(200),
            Colors.transparent,
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 进度条 ──
          _buildProgressBar(context, state),
          const SizedBox(height: 4),
          // ── 控制按钮行 ──
          Row(
            children: [
              // 时间显示
              Text(
                '${state.positionText} / ${state.durationText}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontFamily: 'Consolas',
                ),
              ),
              const SizedBox(width: 16),
              // 上一个
              _ControlButton(
                icon: Icons.skip_previous_rounded,
                onTap: () => bloc.add(PlayerPrevious()),
                size: 22,
              ),
              const SizedBox(width: 4),
              // 快退
              _ControlButton(
                icon: Icons.replay_5_rounded,
                onTap: () => bloc.add(const PlayerSeekBackward()),
                size: 22,
              ),
              const SizedBox(width: 8),
              // 播放/暂停
              _ControlButton(
                icon: state.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onTap: () => bloc.add(PlayerPlayPause()),
                size: 32,
                isPrimary: true,
              ),
              const SizedBox(width: 8),
              // 快进
              _ControlButton(
                icon: Icons.forward_5_rounded,
                onTap: () => bloc.add(const PlayerSeekForward()),
                size: 22,
              ),
              const SizedBox(width: 4),
              // 下一个
              _ControlButton(
                icon: Icons.skip_next_rounded,
                onTap: () => bloc.add(PlayerNext()),
                size: 22,
              ),
              const Spacer(),
              // 音量
              _buildVolumeControl(context, state),
              const SizedBox(width: 12),
              // 倍速
              _buildSpeedSelector(context, state),
              const SizedBox(width: 8),
              // 全屏 (保留)
              _ControlButton(
                icon: _isFullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
                onTap: () {
                  // TODO: 全屏切换
                },
                size: 22,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(BuildContext context, PlayerState state) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        activeTrackColor: AppTheme.primary,
        inactiveTrackColor: Colors.white24,
        thumbColor: AppTheme.primary,
      ),
      child: Slider(
        value: state.progress.clamp(0.0, 1.0),
        onChanged: (value) {
          final position = Duration(
            milliseconds: (value * state.duration.inMilliseconds).toInt(),
          );
          context.read<PlayerBloc>().add(PlayerSeek(position));
        },
      ),
    );
  }

  Widget _buildVolumeControl(BuildContext context, PlayerState state) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ControlButton(
          icon: state.volume == 0
              ? Icons.volume_off_rounded
              : state.volume < 0.5
                  ? Icons.volume_down_rounded
                  : Icons.volume_up_rounded,
          onTap: () {
            final newVol = state.volume > 0 ? 0.0 : 1.0;
            context.read<PlayerBloc>().add(PlayerSetVolume(newVol));
          },
          size: 20,
        ),
        SizedBox(
          width: 80,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
              activeTrackColor: AppTheme.secondary,
              inactiveTrackColor: Colors.white24,
              thumbColor: AppTheme.secondary,
            ),
            child: Slider(
              value: state.volume.clamp(0.0, 1.0),
              onChanged: (v) {
                context.read<PlayerBloc>().add(PlayerSetVolume(v));
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedSelector(BuildContext context, PlayerState state) {
    return PopupMenuButton<double>(
      initialValue: state.speed,
      onSelected: (speed) {
        context.read<PlayerBloc>().add(PlayerSetSpeed(speed));
      },
      offset: const Offset(0, -200),
      color: AppTheme.surfaceVariant,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      itemBuilder: (_) => kSpeedOptions
          .map((s) => PopupMenuItem(
                value: s,
                child: Text(
                  '${s}x',
                  style: TextStyle(
                    color: state.speed == s
                        ? AppTheme.primary
                        : AppTheme.onSurface,
                    fontWeight:
                        state.speed == s ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white30),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '${state.speed}x',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ),
    );
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
  }

  void _showControls() {
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
  }

  void _handleKeyEvent(KeyEvent event, BuildContext context) {
    if (event is! KeyDownEvent) return;
    final bloc = context.read<PlayerBloc>();

    switch (event.logicalKey) {
      case LogicalKeyboardKey.space:
        bloc.add(PlayerPlayPause());
        break;
      case LogicalKeyboardKey.arrowRight:
        bloc.add(const PlayerSeekForward());
        break;
      case LogicalKeyboardKey.arrowLeft:
        bloc.add(const PlayerSeekBackward());
        break;
      case LogicalKeyboardKey.arrowUp:
        bloc.add(PlayerSetVolume(
          (bloc.state.volume + kVolumeStep).clamp(0.0, 1.0),
        ));
        break;
      case LogicalKeyboardKey.arrowDown:
        bloc.add(PlayerSetVolume(
          (bloc.state.volume - kVolumeStep).clamp(0.0, 1.0),
        ));
        break;
      default:
        break;
    }
  }
}

/// 控制按钮组件
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool isPrimary;

  const _ControlButton({
    required this.icon,
    required this.onTap,
    this.size = 24,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: size,
            color: isPrimary ? AppTheme.primary : Colors.white,
          ),
        ),
      ),
    );
  }
}
