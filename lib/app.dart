import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:player/core/router/app_router.dart';
import 'package:player/core/theme/app_theme.dart';
import 'package:player/core/constants.dart';
import 'package:player/features/player/bloc/player_bloc.dart';
import 'package:player/features/download/bloc/download_bloc.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PlayerBloc()),
        BlocProvider(create: (_) => DownloadBloc()),
      ],
      child: MaterialApp.router(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: appRouter,
      ),
    );
  }
}

