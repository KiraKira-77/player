import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/data/database/app_database.dart';
import 'package:player/data/services/library_service.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/player/bloc/player_event.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _libraryService = LibraryService.instance;
  bool _isGridView = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(context),
        Expanded(child: _buildMediaList()),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        children: [
          // 标题
          const Text(
            '媒体库',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.onSurface,
            ),
          ),
          const Spacer(),
          // 视图切换
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                _ViewToggle(
                  icon: Icons.grid_view_rounded,
                  isActive: _isGridView,
                  onTap: () => setState(() => _isGridView = true),
                ),
                _ViewToggle(
                  icon: Icons.list_rounded,
                  isActive: !_isGridView,
                  onTap: () => setState(() => _isGridView = false),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 添加文件夹
          _ActionButton(
            icon: Icons.create_new_folder_outlined,
            label: '添加文件夹',
            onTap: () => _addFolder(context),
          ),
          const SizedBox(width: 8),
          // 添加文件
          _ActionButton(
            icon: Icons.add_rounded,
            label: '添加文件',
            onTap: () => _addFiles(context),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaList() {
    return StreamBuilder<List<MediaFile>>(
      stream: _libraryService.watchAllMedia(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primary),
          );
        }

        final media = snapshot.data ?? [];
        if (media.isEmpty) {
          return _buildEmptyLibrary();
        }

        if (_isGridView) {
          return _buildGrid(media);
        }
        return _buildList(media);
      },
    );
  }

  Widget _buildEmptyLibrary() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.video_library_outlined,
            size: 72,
            color: AppTheme.onSurfaceDim.withAlpha(60),
          ),
          const SizedBox(height: 16),
          Text(
            '媒体库是空的',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppTheme.onSurfaceDim.withAlpha(120),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击"添加文件夹"或"添加文件"来开始',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.onSurfaceDim.withAlpha(80),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<MediaFile> media) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 280,
          childAspectRatio: 16 / 12,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: media.length,
        itemBuilder: (context, index) => _MediaGridItem(
          media: media[index],
          onTap: () => _playMedia(context, media[index]),
          onDelete: () => _deleteMedia(media[index]),
        ),
      ),
    );
  }

  Widget _buildList(List<MediaFile> media) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: media.length,
      itemBuilder: (context, index) => _MediaListItem(
        media: media[index],
        onTap: () => _playMedia(context, media[index]),
        onDelete: () => _deleteMedia(media[index]),
      ),
    );
  }

  void _playMedia(BuildContext context, MediaFile media) {
    context.read<PlayerBloc>().add(PlayerOpenFile(
          filePath: media.path,
          title: media.title,
          mediaId: media.id,
          startPosition: media.lastPosition,
        ));
  }

  Future<void> _addFolder(BuildContext ctx) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null) {
      await _libraryService.addWatchFolder(result);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('已扫描文件夹'),
          backgroundColor: AppTheme.surfaceVariant,
        ),
      );
    }
  }

  Future<void> _addFiles(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: true,
    );
    if (result != null) {
      final db = AppDatabase.instance;
      for (final file in result.files) {
        if (file.path != null) {
          final f = File(file.path!);
          final stat = await f.stat();
          final ext = file.path!.split('.').last.toLowerCase();
          final title = file.name.contains('.')
              ? file.name.substring(0, file.name.lastIndexOf('.'))
              : file.name;
          await db.insertMedia(MediaFilesCompanion.insert(
            path: file.path!,
            title: title,
            fileSize: stat.size,
            format: ext,
          ));
        }
      }
    }
  }

  Future<void> _deleteMedia(MediaFile media) async {
    await _libraryService.removeMedia(media.id);
  }
}

// ── 网格卡片 ──────────────────────────────────────────

class _MediaGridItem extends StatefulWidget {
  final MediaFile media;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MediaGridItem({
    required this.media,
    required this.onTap,
    required this.onDelete,
  });

  @override
  State<_MediaGridItem> createState() => _MediaGridItemState();
}

class _MediaGridItemState extends State<_MediaGridItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _hovered ? AppTheme.surfaceVariant : AppTheme.card,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: _hovered
                  ? AppTheme.primary.withAlpha(80)
                  : Colors.transparent,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withAlpha(20),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 缩略图区域
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusM),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // 图标占位
                      Center(
                        child: Icon(
                          Icons.movie_outlined,
                          size: 42,
                          color: AppTheme.onSurfaceDim.withAlpha(40),
                        ),
                      ),
                      // 格式标签
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(180),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            widget.media.format.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      // 播放按钮（悬停显示）
                      if (_hovered)
                        Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: AppTheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      // 进度条
                      if (widget.media.lastPosition > 0 &&
                          widget.media.duration != null &&
                          widget.media.duration! > 0)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(
                            value: widget.media.lastPosition /
                                widget.media.duration!,
                            backgroundColor: Colors.transparent,
                            color: AppTheme.accent,
                            minHeight: 3,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // 文件信息
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.media.title,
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
                      _formatFileSize(widget.media.fileSize),
                      style: TextStyle(
                        color: AppTheme.onSurfaceDim.withAlpha(120),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 列表项 ──────────────────────────────────────────

class _MediaListItem extends StatelessWidget {
  final MediaFile media;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MediaListItem({
    required this.media,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.movie_outlined,
              color: AppTheme.primary,
              size: 22,
            ),
          ),
          title: Text(
            media.title,
            style: const TextStyle(
              color: AppTheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${media.format.toUpperCase()} · ${_formatFileSize(media.fileSize)}',
            style: TextStyle(
              color: AppTheme.onSurfaceDim.withAlpha(120),
              fontSize: 12,
            ),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppTheme.onSurfaceDim,
            onPressed: onDelete,
          ),
          onTap: onTap,
          hoverColor: AppTheme.surfaceVariant,
        ),
      ),
    );
  }
}

// ── 工具组件 ──────────────────────────────────────────

class _ViewToggle extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ViewToggle({
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.primary.withAlpha(30) : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isActive ? AppTheme.primary : AppTheme.onSurfaceDim,
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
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
              Icon(icon, size: 16, color: AppTheme.onSurface),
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

// ── 工具函数 ──────────────────────────────────────────

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
