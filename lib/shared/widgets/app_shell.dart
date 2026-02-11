import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:player/core/theme/app_theme.dart';

/// 应用主壳 — 侧边导航栏 + 内容区
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Row(
        children: [
          // ── 侧边导航栏 ──
          _buildNavRail(context),
          // ── 分割线 ──
          Container(width: 1, color: AppTheme.onSurfaceDim.withAlpha(20)),
          // ── 内容区 ──
          Expanded(child: navigationShell),
        ],
      ),
    );
  }

  Widget _buildNavRail(BuildContext context) {
    return Container(
      width: 72,
      color: AppTheme.surface,
      child: Column(
        children: [
          const SizedBox(height: 16),
          // App Logo
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primary, AppTheme.accent],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 24),
          // 导航项
          _NavItem(
            icon: Icons.video_library_outlined,
            activeIcon: Icons.video_library_rounded,
            label: '媒体库',
            isActive: navigationShell.currentIndex == 0,
            onTap: () => navigationShell.goBranch(0),
          ),
          _NavItem(
            icon: Icons.play_circle_outline_rounded,
            activeIcon: Icons.play_circle_rounded,
            label: '播放',
            isActive: navigationShell.currentIndex == 1,
            onTap: () => navigationShell.goBranch(1),
          ),
          _NavItem(
            icon: Icons.downloading_outlined,
            activeIcon: Icons.downloading_rounded,
            label: '下载',
            isActive: navigationShell.currentIndex == 2,
            onTap: () => navigationShell.goBranch(2),
          ),
          _NavItem(
            icon: Icons.travel_explore_outlined,
            activeIcon: Icons.travel_explore_rounded,
            label: '搜索',
            isActive: navigationShell.currentIndex == 3,
            onTap: () => navigationShell.goBranch(3),
          ),
          _NavItem(
            icon: Icons.history_outlined,
            activeIcon: Icons.history_rounded,
            label: '历史',
            isActive: navigationShell.currentIndex == 4,
            onTap: () => navigationShell.goBranch(4),
          ),
          const Spacer(),
          // 设置
          _NavItem(
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
            label: '设置',
            isActive: false,
            onTap: () {
              // TODO: 设置页面
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: widget.isActive
                  ? AppTheme.primary.withAlpha(25)
                  : _hovered
                      ? AppTheme.onSurfaceDim.withAlpha(15)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.isActive ? widget.activeIcon : widget.icon,
                  color: widget.isActive
                      ? AppTheme.primary
                      : _hovered
                          ? AppTheme.onSurface
                          : AppTheme.onSurfaceDim,
                  size: 22,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.isActive
                        ? AppTheme.primary
                        : AppTheme.onSurfaceDim,
                    fontSize: 10,
                    fontWeight:
                        widget.isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
