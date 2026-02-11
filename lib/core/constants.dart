/// 应用名称
const String kAppName = 'KiraPlayer';

/// 应用版本
const String kAppVersion = '0.1.0';

/// 支持的视频文件扩展名
const List<String> kVideoExtensions = [
  'mp4', 'mkv', 'avi', 'wmv', 'flv', 'mov', 'webm',
  'm4v', 'ts', 'rmvb', 'rm', '3gp', 'mpg', 'mpeg',
  'vob', 'divx', 'f4v', 'ogv', 'asf',
];

/// 支持的字幕文件扩展名
const List<String> kSubtitleExtensions = [
  'srt', 'ass', 'ssa', 'sub', 'vtt', 'lrc',
];

/// 默认窗口尺寸
const double kDefaultWindowWidth = 1280;
const double kDefaultWindowHeight = 780;
const double kMinWindowWidth = 900;
const double kMinWindowHeight = 600;

/// 播放器快进/快退秒数
const int kSeekSeconds = 5;
const int kLongSeekSeconds = 30;

/// 音量步长
const double kVolumeStep = 0.05;

/// 倍速选项
const List<double> kSpeedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0];
