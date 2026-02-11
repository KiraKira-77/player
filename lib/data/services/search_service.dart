import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 资源搜索服务 — 对接公开种子搜索 API
///
/// 支持多个搜索源，提供统一的搜索结果接口。
/// 搜索源为可配置的公开 torrent 搜索 API。
class SearchService {
  SearchService._();
  static final SearchService instance = SearchService._();

  final http.Client _http = http.Client();

  /// 搜索源列表（可扩展）
  final List<SearchSource> _sources = [
    SearchSource(
      name: 'Default API',
      baseUrl: '', // 用户可自行配置
      enabled: false,
    ),
  ];

  List<SearchSource> get sources => List.unmodifiable(_sources);

  /// 添加自定义搜索源
  void addSource(SearchSource source) {
    _sources.add(source);
  }

  /// 移除搜索源
  void removeSource(int index) {
    if (index >= 0 && index < _sources.length) {
      _sources.removeAt(index);
    }
  }

  /// 搜索资源
  ///
  /// 返回合并后的搜索结果列表。
  /// 如果没有可用搜索源，返回空列表。
  Future<List<SearchResult>> search(String query, {int page = 1}) async {
    if (query.trim().isEmpty) return [];

    final results = <SearchResult>[];

    for (final source in _sources.where((s) => s.enabled)) {
      try {
        final sourceResults = await _searchFromSource(source, query, page);
        results.addAll(sourceResults);
      } catch (e) {
        debugPrint('[SearchService] Error from ${source.name}: $e');
      }
    }

    // 按 Seeders 数量降序排序
    results.sort((a, b) => b.seeders.compareTo(a.seeders));
    return results;
  }

  Future<List<SearchResult>> _searchFromSource(
    SearchSource source,
    String query,
    int page,
  ) async {
    if (source.baseUrl.isEmpty) return [];

    final url = '${source.baseUrl}?q=${Uri.encodeQueryComponent(query)}&p=$page';

    final response = await _http
        .get(
          Uri.parse(url),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) return [];

    // 尝试解析通用 JSON 格式
    final data = jsonDecode(response.body);

    if (data is List) {
      return data
          .map((item) => _parseResult(item as Map<String, dynamic>, source.name))
          .toList();
    }

    if (data is Map && data.containsKey('results')) {
      return (data['results'] as List)
          .map((item) => _parseResult(item as Map<String, dynamic>, source.name))
          .toList();
    }

    return [];
  }

  SearchResult _parseResult(Map<String, dynamic> json, String sourceName) {
    return SearchResult(
      title: json['title'] as String? ??
          json['name'] as String? ??
          'Unknown',
      magnetUri: json['magnet'] as String? ??
          json['magnetUri'] as String? ??
          json['magnet_uri'] as String? ??
          '',
      size: _parseInt(json['size']) ?? _parseInt(json['filesize']) ?? 0,
      seeders: _parseInt(json['seeders']) ?? _parseInt(json['seed']) ?? 0,
      leechers: _parseInt(json['leechers']) ?? _parseInt(json['leech']) ?? 0,
      source: sourceName,
      category: json['category'] as String? ?? '',
      uploadDate: json['date'] as String? ??
          json['upload_date'] as String? ??
          '',
    );
  }

  int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  void dispose() {
    _http.close();
  }
}

// ── 数据模型 ──────────────────────────────────────────

/// 搜索源配置
class SearchSource {
  final String name;
  final String baseUrl;
  bool enabled;

  SearchSource({
    required this.name,
    required this.baseUrl,
    this.enabled = true,
  });
}

/// 搜索结果
class SearchResult {
  final String title;
  final String magnetUri;
  final int size;        // bytes
  final int seeders;
  final int leechers;
  final String source;
  final String category;
  final String uploadDate;

  const SearchResult({
    required this.title,
    required this.magnetUri,
    required this.size,
    required this.seeders,
    required this.leechers,
    required this.source,
    this.category = '',
    this.uploadDate = '',
  });

  /// 格式化文件大小
  String get sizeFormatted {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
