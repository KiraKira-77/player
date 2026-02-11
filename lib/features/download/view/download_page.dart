import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/features/download/bloc/download_bloc.dart';
import 'package:player/features/download/bloc/download_event.dart';
import 'package:player/features/download/bloc/download_state.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/player/bloc/player_event.dart';

class DownloadPage extends StatelessWidget {
  const DownloadPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DownloadBloc, DownloadState>(
      builder: (context, state) {
        return Column(
          children: [
            _buildHeader(context, state),
            Expanded(child: _buildContent(context, state)),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, DownloadState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        children: [
          const Text(
            '下载管理',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(width: 16),
          // 全局速度
          if (state.globalDownloadSpeed > 0 || state.globalUploadSpeed > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_downward_rounded,
                      size: 14, color: AppTheme.primary),
                  const SizedBox(width: 4),
                  Text(
                    _formatSpeed(state.globalDownloadSpeed),
                    style: const TextStyle(
                        color: AppTheme.primary, fontSize: 12),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_upward_rounded,
                      size: 14, color: AppTheme.accent),
                  const SizedBox(width: 4),
                  Text(
                    _formatSpeed(state.globalUploadSpeed),
                    style:
                        const TextStyle(color: AppTheme.accent, fontSize: 12),
                  ),
                ],
              ),
            ),
          const Spacer(),
          // 操作按钮
          _HeaderButton(
            icon: Icons.link_rounded,
            label: '磁力链接',
            onTap: () => _showMagnetDialog(context),
          ),
          const SizedBox(width: 8),
          _HeaderButton(
            icon: Icons.file_open_outlined,
            label: '种子文件',
            onTap: () => _addTorrentFile(context),
          ),
          const SizedBox(width: 8),
          _HeaderButton(
            icon: Icons.add_link_rounded,
            label: 'URL',
            onTap: () => _showUrlDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, DownloadState state) {
    if (state.status == DownloadStatus.loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 16),
            Text('正在连接 aria2c...', style: TextStyle(color: Colors.white38)),
          ],
        ),
      );
    }

    if (!state.aria2Available) {
      return _buildAria2NotFound();
    }

    if (state.tasks.isEmpty) {
      return _buildEmptyState();
    }

    return _buildTaskList(context, state);
  }

  Widget _buildAria2NotFound() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber_rounded,
              size: 64, color: Colors.amber.withAlpha(160)),
          const SizedBox(height: 16),
          const Text(
            '未找到 aria2c',
            style: TextStyle(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            '请安装 aria2 并将 aria2c.exe 添加到 PATH\n'
            '或将 aria2c.exe 放到应用目录下',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.onSurfaceDim.withAlpha(120),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('下载 aria2'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_download_outlined,
              size: 72, color: AppTheme.onSurfaceDim.withAlpha(60)),
          const SizedBox(height: 16),
          Text(
            '没有下载任务',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppTheme.onSurfaceDim.withAlpha(120),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '添加磁力链接、种子文件或 URL 开始下载',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.onSurfaceDim.withAlpha(80),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(BuildContext context, DownloadState state) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: state.tasks.length,
      itemBuilder: (context, index) {
        final task = state.tasks[index];
        return _DownloadTaskCard(
          task: task,
          onPause: () =>
              context.read<DownloadBloc>().add(DownloadPause(task.gid)),
          onResume: () =>
              context.read<DownloadBloc>().add(DownloadResume(task.gid)),
          onRemove: () =>
              context.read<DownloadBloc>().add(DownloadRemove(task.gid)),
          onPlay: () => _playTask(context, task),
        );
      },
    );
  }

  void _playTask(BuildContext context, DownloadTaskInfo task) {
    if (task.filePath != null) {
      context.read<PlayerBloc>().add(PlayerOpenFile(
            filePath: task.filePath!,
            title: task.name,
          ));
    }
  }

  void _showMagnetDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceVariant,
        title: const Text('添加磁力链接',
            style: TextStyle(color: AppTheme.onSurface)),
        content: SizedBox(
          width: 500,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            style: const TextStyle(color: AppTheme.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'magnet:?xt=urn:btih:...',
              hintStyle: TextStyle(color: AppTheme.onSurfaceDim.withAlpha(80)),
              filled: true,
              fillColor: AppTheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                context.read<DownloadBloc>().add(DownloadAddMagnet(text));
                Navigator.pop(dialogContext);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  void _showUrlDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceVariant,
        title:
            const Text('添加 URL', style: TextStyle(color: AppTheme.onSurface)),
        content: SizedBox(
          width: 500,
          child: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: AppTheme.onSurface, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'https://example.com/video.mp4',
              hintStyle: TextStyle(color: AppTheme.onSurfaceDim.withAlpha(80)),
              filled: true,
              fillColor: AppTheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                context.read<DownloadBloc>().add(DownloadAddUrl(text));
                Navigator.pop(dialogContext);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  Future<void> _addTorrentFile(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['torrent'],
    );
    if (result != null && result.files.isNotEmpty && result.files.first.path != null) {
      if (!context.mounted) return;
      context
          .read<DownloadBloc>()
          .add(DownloadAddTorrent(result.files.first.path!));
    }
  }
}

// ── 下载任务卡片 ──────────────────────────────────────

class _DownloadTaskCard extends StatelessWidget {
  final DownloadTaskInfo task;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRemove;
  final VoidCallback onPlay;

  const _DownloadTaskCard({
    required this.task,
    required this.onPause,
    required this.onResume,
    required this.onRemove,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _statusBorderColor.withAlpha(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 第一行：名称 + 操作按钮
          Row(
            children: [
              // 状态图标
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _statusColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_statusIcon, size: 16, color: _statusColor),
              ),
              const SizedBox(width: 10),
              // 文件名
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.name,
                      style: const TextStyle(
                        color: AppTheme.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _statusInfo,
                      style: TextStyle(
                        color: AppTheme.onSurfaceDim.withAlpha(100),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              // 操作按钮
              if (task.status == 'active')
                _SmallButton(
                    icon: Icons.pause_rounded, onTap: onPause),
              if (task.status == 'paused' || task.status == 'waiting')
                _SmallButton(
                    icon: Icons.play_arrow_rounded, onTap: onResume),
              if (task.filePath != null &&
                  (task.status == 'active' || task.status == 'complete'))
                _SmallButton(
                  icon: Icons.ondemand_video_rounded,
                  onTap: onPlay,
                  color: AppTheme.accent,
                ),
              _SmallButton(
                icon: Icons.close_rounded,
                onTap: onRemove,
                color: Colors.red.withAlpha(180),
              ),
            ],
          ),
          // 进度条
          if (task.status == 'active' || task.status == 'paused') ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: task.progress.clamp(0.0, 1.0),
                backgroundColor: AppTheme.surface,
                color: task.status == 'active'
                    ? AppTheme.primary
                    : AppTheme.onSurfaceDim,
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '${(task.progress * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: AppTheme.onSurfaceDim.withAlpha(120),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_formatSize(task.completedLength)} / ${_formatSize(task.totalLength)}',
                  style: TextStyle(
                    color: AppTheme.onSurfaceDim.withAlpha(100),
                    fontSize: 11,
                    fontFamily: 'Consolas',
                  ),
                ),
                const Spacer(),
                if (task.downloadSpeed > 0)
                  Text(
                    '↓ ${_formatSpeed(task.downloadSpeed)}',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color get _statusColor {
    switch (task.status) {
      case 'active':
        return AppTheme.primary;
      case 'paused':
      case 'waiting':
        return AppTheme.secondary;
      case 'complete':
        return Colors.green;
      case 'error':
        return Colors.red;
      default:
        return AppTheme.onSurfaceDim;
    }
  }

  Color get _statusBorderColor => _statusColor;

  IconData get _statusIcon {
    switch (task.status) {
      case 'active':
        return Icons.downloading_rounded;
      case 'paused':
        return Icons.pause_circle_outline;
      case 'waiting':
        return Icons.hourglass_empty_rounded;
      case 'complete':
        return Icons.check_circle_outline_rounded;
      case 'error':
        return Icons.error_outline_rounded;
      default:
        return Icons.help_outline;
    }
  }

  String get _statusInfo {
    switch (task.status) {
      case 'active':
        return '下载中';
      case 'paused':
        return '已暂停';
      case 'waiting':
        return '等待中';
      case 'complete':
        return '已完成 · ${_formatSize(task.totalLength)}';
      case 'error':
        return '下载失败';
      default:
        return task.status;
    }
  }
}

// ── 工具组件 ──────────────────────────────────────────

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.onSurfaceDim.withAlpha(40)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const _SmallButton({
    required this.icon,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 16,
              color: color ?? AppTheme.onSurfaceDim,
            ),
          ),
        ),
      ),
    );
  }
}

// ── 工具函数 ──────────────────────────────────────────

String _formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String _formatSpeed(int bytesPerSec) {
  if (bytesPerSec < 1024) return '$bytesPerSec B/s';
  if (bytesPerSec < 1024 * 1024) {
    return '${(bytesPerSec / 1024).toStringAsFixed(1)} KB/s';
  }
  return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
}
