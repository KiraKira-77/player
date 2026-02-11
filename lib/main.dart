import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';
import 'package:player/core/constants.dart';
import 'package:player/data/services/player_service.dart';
import 'package:player/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化 media_kit
  MediaKit.ensureInitialized();

  // 初始化播放器服务
  await PlayerService.instance.initialize();

  // 初始化窗口管理
  await windowManager.ensureInitialized();
  const windowOptions = WindowOptions(
    size: Size(kDefaultWindowWidth, kDefaultWindowHeight),
    minimumSize: Size(kMinWindowWidth, kMinWindowHeight),
    center: true,
    backgroundColor: Colors.transparent,
    titleBarStyle: TitleBarStyle.hidden,
    title: kAppName,
  );
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const App());
}
