import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:player/features/library/view/library_page.dart';
import 'package:player/features/player/view/player_page.dart';
import 'package:player/features/download/view/download_page.dart';
import 'package:player/features/search/view/search_page.dart';
import 'package:player/features/history/view/history_page.dart';
import 'package:player/shared/widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/library',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        // 媒体库
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/library',
              builder: (context, state) => const LibraryPage(),
            ),
          ],
        ),
        // 播放器
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/player',
              builder: (context, state) => const PlayerPage(),
            ),
          ],
        ),
        // 下载
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/download',
              builder: (context, state) => const DownloadPage(),
            ),
          ],
        ),
        // 搜索
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (context, state) => const SearchPage(),
            ),
          ],
        ),
        // 历史与收藏
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              builder: (context, state) => const HistoryPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);

