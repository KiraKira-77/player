import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ── 色板 ──────────────────────────────────────────
  static const Color _primary = Color(0xFF6C63FF); // 主色 - 柔紫
  static const Color _secondary = Color(0xFF00D4AA); // 辅色 - 青绿
  static const Color _accent = Color(0xFFFF6B9D); // 强调色 - 粉红
  static const Color _surface = Color(0xFF1A1A2E); // 表面色 - 深蓝黑
  static const Color _surfaceVariant = Color(0xFF16213E); // 变体表面
  static const Color _background = Color(0xFF0F0F23); // 背景色 - 极深蓝
  static const Color _card = Color(0xFF1E1E3A); // 卡片色
  static const Color _error = Color(0xFFFF5252);
  static const Color _onSurface = Color(0xFFE4E4F0); // 表面文字
  static const Color _onSurfaceDim = Color(0xFF8888AA); // 弱化文字

  // ── 圆角 ──────────────────────────────────────────
  static const double radiusS = 8;
  static const double radiusM = 12;
  static const double radiusL = 16;
  static const double radiusXL = 24;

  // ── 间距 ──────────────────────────────────────────
  static const double spacingXS = 4;
  static const double spacingS = 8;
  static const double spacingM = 16;
  static const double spacingL = 24;
  static const double spacingXL = 32;

  // ── 暗色主题 ──────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Segoe UI',
      colorScheme: const ColorScheme.dark(
        primary: _primary,
        secondary: _secondary,
        tertiary: _accent,
        surface: _surface,
        surfaceContainerHighest: _surfaceVariant,
        error: _error,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: _onSurface,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: _background,
      cardColor: _card,

      // ── AppBar ──
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: _onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: _onSurface),
      ),

      // ── Card ──
      cardTheme: CardThemeData(
        color: _card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusM),
        ),
      ),

      // ── NavigationRail ──
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: _surface,
        selectedIconTheme: const IconThemeData(color: _primary, size: 24),
        unselectedIconTheme: const IconThemeData(color: _onSurfaceDim, size: 24),
        selectedLabelTextStyle: const TextStyle(
          color: _primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: const TextStyle(
          color: _onSurfaceDim,
          fontSize: 12,
        ),
        indicatorColor: _primary.withAlpha(30),
      ),

      // ── IconButton ──
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: _onSurface,
        ),
      ),

      // ── Slider ──
      sliderTheme: SliderThemeData(
        activeTrackColor: _primary,
        inactiveTrackColor: _onSurfaceDim.withAlpha(60),
        thumbColor: _primary,
        overlayColor: _primary.withAlpha(40),
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
      ),

      // ── Text ──
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: _onSurface,
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: _onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: _onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: _onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: TextStyle(color: _onSurface, fontSize: 14),
        bodyMedium: TextStyle(color: _onSurfaceDim, fontSize: 13),
        bodySmall: TextStyle(color: _onSurfaceDim, fontSize: 12),
        labelLarge: TextStyle(
          color: _onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),

      // ── Tooltip ──
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: _surfaceVariant,
          borderRadius: BorderRadius.circular(radiusS),
          border: Border.all(color: _onSurfaceDim.withAlpha(30)),
        ),
        textStyle: const TextStyle(color: _onSurface, fontSize: 12),
      ),

      // ── Divider ──
      dividerTheme: DividerThemeData(
        color: _onSurfaceDim.withAlpha(30),
        thickness: 1,
      ),
    );
  }

  // ── 扩展颜色（便于引用）──
  static const Color primary = _primary;
  static const Color secondary = _secondary;
  static const Color accent = _accent;
  static const Color surface = _surface;
  static const Color surfaceVariant = _surfaceVariant;
  static const Color background = _background;
  static const Color card = _card;
  static const Color onSurface = _onSurface;
  static const Color onSurfaceDim = _onSurfaceDim;
}
