import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/data/database/app_database.dart';
import 'package:player/data/services/history_service.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/player/bloc/player_event.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _historyService = HistoryService.instance;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildHistoryTab(),
              _buildFavoritesTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '历史与收藏',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.onSurface,
                ),
              ),
              const Spacer(),
              // 清空历史
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _confirmClearHistory,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_sweep_outlined,
                            size: 16,
                            color: AppTheme.onSurfaceDim.withAlpha(120)),
                        const SizedBox(width: 4),
                        Text(
                          '清空历史',
                          style: TextStyle(
                              color: AppTheme.onSurfaceDim.withAlpha(120),
                              fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppTheme.primary,
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.onSurfaceDim,
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(text: '播放历史'),
              Tab(text: '我的收藏'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return StreamBuilder<List<PlayHistory>>(
      stream: _historyService.watchAllHistory(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return _EmptyView(
            icon: Icons.history_rounded,
            title: '没有播放记录',
            subtitle: '播放视频后会在这里显示',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return _HistoryItem(
              title: item.title,
              subtitle: _formatSource(item.source),
              date: _formatDate(item.playedAt),
              icon: _sourceIcon(item.source),
              onTap: () => _playHistory(item),
              onDelete: () => _historyService.deleteHistory(item.id),
            );
          },
        );
      },
    );
  }

  Widget _buildFavoritesTab() {
    return StreamBuilder<List<Favorite>>(
      stream: _historyService.watchAllFavorites(),
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return _EmptyView(
            icon: Icons.star_outline_rounded,
            title: '没有收藏',
            subtitle: '将喜欢的视频加入收藏',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return _HistoryItem(
              title: item.title,
              subtitle:
                  '${_formatSource(item.source)}${item.format != null ? ' · ${item.format!.toUpperCase()}' : ''}',
              date: _formatDate(item.addedAt),
              icon: Icons.star_rounded,
              iconColor: Colors.amber,
              onTap: () => _playFavorite(item),
              onDelete: () => _historyService.deleteFavorite(item.id),
            );
          },
        );
      },
    );
  }

  void _playHistory(PlayHistory item) {
    context.read<PlayerBloc>().add(PlayerOpenFile(
          filePath: item.path,
          title: item.title,
          startPosition: item.lastPosition,
        ));
  }

  void _playFavorite(Favorite item) {
    context.read<PlayerBloc>().add(PlayerOpenFile(
          filePath: item.path,
          title: item.title,
        ));
  }

  void _confirmClearHistory() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceVariant,
        title: const Text('清空播放历史',
            style: TextStyle(color: AppTheme.onSurface)),
        content: const Text('确定要清空所有播放历史吗？此操作不可撤消。',
            style: TextStyle(color: AppTheme.onSurfaceDim)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              _historyService.clearAllHistory();
              Navigator.pop(dialogContext);
            },
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red.withAlpha(180)),
            child: const Text('清空'),
          ),
        ],
      ),
    );
  }

  String _formatSource(String source) {
    switch (source) {
      case 'local':
        return '本地文件';
      case 'url':
        return '在线播放';
      case 'magnet':
        return '磁力下载';
      case 'search':
        return '搜索发现';
      default:
        return source;
    }
  }

  IconData _sourceIcon(String source) {
    switch (source) {
      case 'local':
        return Icons.folder_outlined;
      case 'url':
        return Icons.link_rounded;
      case 'magnet':
        return Icons.downloading_rounded;
      default:
        return Icons.play_circle_outline;
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    return '${dt.month}/${dt.day}';
  }
}

// ── 列表项 ──────────────────────────────────────────

class _HistoryItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final String date;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _HistoryItem({
    required this.title,
    required this.subtitle,
    required this.date,
    required this.icon,
    this.iconColor,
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (iconColor ?? AppTheme.primary).withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon,
                size: 18, color: iconColor ?? AppTheme.primary),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: AppTheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '$subtitle · $date',
            style: TextStyle(
              color: AppTheme.onSurfaceDim.withAlpha(100),
              fontSize: 11,
            ),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, size: 16),
            color: AppTheme.onSurfaceDim.withAlpha(80),
            onPressed: onDelete,
          ),
          onTap: onTap,
          hoverColor: AppTheme.surfaceVariant,
        ),
      ),
    );
  }
}

// ── 空状态 ──────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyView({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppTheme.onSurfaceDim.withAlpha(50)),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppTheme.onSurfaceDim.withAlpha(120),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.onSurfaceDim.withAlpha(80),
            ),
          ),
        ],
      ),
    );
  }
}
