import 'package:flutter/material.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/data/services/search_service.dart';
import 'package:player/features/download/bloc/download_bloc.dart';
import 'package:player/features/download/bloc/download_event.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/player/bloc/player_event.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();
  final _searchService = SearchService.instance;
  List<SearchResult> _results = [];
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await _searchService.search(query);
      setState(() {
        _results = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '资源搜索',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.onSurface,
                ),
              ),
              const Spacer(),
              // 在线 URL 播放
              _ActionBtn(
                icon: Icons.link_rounded,
                label: '播放 URL',
                onTap: () => _showUrlPlayDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 搜索栏
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onSubmitted: (_) => _search(),
                    style: const TextStyle(
                        color: AppTheme.onSurface, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: '搜索视频资源...',
                      hintStyle:
                          TextStyle(color: AppTheme.onSurfaceDim.withAlpha(80)),
                      prefixIcon: const Icon(Icons.search_rounded,
                          size: 20, color: AppTheme.onSurfaceDim),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _search,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  minimumSize: const Size(72, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('搜索'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 48, color: Colors.red.withAlpha(150)),
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: AppTheme.onSurfaceDim.withAlpha(120))),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return _buildEmptyState();
    }

    return _buildResults();
  }

  Widget _buildEmptyState() {
    final hasSources =
        _searchService.sources.any((s) => s.enabled && s.baseUrl.isNotEmpty);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.travel_explore_rounded,
              size: 72, color: AppTheme.onSurfaceDim.withAlpha(50)),
          const SizedBox(height: 16),
          Text(
            hasSources ? '输入关键词开始搜索' : '请先配置搜索源',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppTheme.onSurfaceDim.withAlpha(120),
            ),
          ),
          if (!hasSources) ...[
            const SizedBox(height: 8),
            Text(
              '目前没有可用的搜索源\n你也可以直接粘贴磁力链接到下载页面',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.onSurfaceDim.withAlpha(80)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResults() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final r = _results[index];
        return _SearchResultCard(
          result: r,
          onDownload: () {
            if (r.magnetUri.isNotEmpty) {
              context
                  .read<DownloadBloc>()
                  .add(DownloadAddMagnet(r.magnetUri));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('已添加下载: ${r.title}'),
                  backgroundColor: AppTheme.surfaceVariant,
                ),
              );
            }
          },
        );
      },
    );
  }

  void _showUrlPlayDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surfaceVariant,
        title: const Text('播放在线 URL',
            style: TextStyle(color: AppTheme.onSurface)),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '支持 HTTP/HLS/DASH 链接（.mp4, .m3u8, .mpd 等）',
                style: TextStyle(
                    color: AppTheme.onSurfaceDim.withAlpha(100), fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                style:
                    const TextStyle(color: AppTheme.onSurface, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'https://example.com/video.mp4',
                  hintStyle:
                      TextStyle(color: AppTheme.onSurfaceDim.withAlpha(80)),
                  filled: true,
                  fillColor: AppTheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty) {
                context.read<PlayerBloc>().add(PlayerOpenFile(
                      filePath: url,
                      title: _extractTitleFromUrl(url),
                    ));
                Navigator.pop(dialogContext);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
            child: const Text('播放'),
          ),
        ],
      ),
    );
  }

  String _extractTitleFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      if (segments.isNotEmpty) {
        final name = segments.last;
        final dot = name.lastIndexOf('.');
        return dot > 0 ? name.substring(0, dot) : name;
      }
    } catch (_) {}
    return 'Online Video';
  }
}

// ── 搜索结果卡片 ──────────────────────────────────────

class _SearchResultCard extends StatelessWidget {
  final SearchResult result;
  final VoidCallback onDownload;

  const _SearchResultCard({
    required this.result,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          // 文件图标
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.movie_outlined,
                size: 18, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          // 信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.title,
                  style: const TextStyle(
                    color: AppTheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _InfoChip(
                        icon: Icons.storage_outlined,
                        text: result.sizeFormatted),
                    const SizedBox(width: 10),
                    _InfoChip(
                        icon: Icons.arrow_upward_rounded,
                        text: '${result.seeders}',
                        color: Colors.green),
                    const SizedBox(width: 6),
                    _InfoChip(
                        icon: Icons.arrow_downward_rounded,
                        text: '${result.leechers}',
                        color: Colors.orange),
                    if (result.source.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        result.source,
                        style: TextStyle(
                          color: AppTheme.onSurfaceDim.withAlpha(80),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          // 下载按钮
          if (result.magnetUri.isNotEmpty)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onDownload,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.download_rounded,
                      size: 18, color: AppTheme.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _InfoChip({
    required this.icon,
    required this.text,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.onSurfaceDim.withAlpha(100);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: c),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(color: c, fontSize: 11)),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionBtn({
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
            border: Border.all(color: AppTheme.primary.withAlpha(80)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      color: AppTheme.primary, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
