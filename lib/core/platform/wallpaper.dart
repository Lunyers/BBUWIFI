import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// 壁纸取色（Monet 思路）：读当前桌面壁纸，挑一个够彩、够大块的颜色当主题 seed。
///
/// 只依赖 `dart:ui` 的图片解码，不引入第三方图像库；读不到壁纸或全是灰度时
/// 返回 null，由调用方回落到设置里的预设主色。
/// 当前平台能不能读到桌面壁纸（只有 Windows 支持，其他平台永远回落预设主色）。
bool get wallpaperSupported => Platform.isWindows;

/// 读当前壁纸原始字节（JPEG/PNG）；读不到返回 null。
Future<Uint8List?> wallpaperBytes() => _wallpaperBytes();

Future<int?> wallpaperSeedColor() async {
  final bytes = await _wallpaperBytes();
  if (bytes == null || bytes.isEmpty) return null;
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 64,
      targetHeight: 64,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    final seed = data == null
        ? null
        : seedFromRgba(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    frame.image.dispose();
    codec.dispose();
    return seed;
  } catch (_) {
    return null;
  }
}

/// 从 RGBA 像素里取一个 seed 色（0xFFRRGGBB）。
///
/// 做法：3 bit/通道量化成色桶，丢掉近灰（饱和度过低）与极暗极亮的像素，
/// 按「像素数 × 饱和度」挑最大桶并取桶内均值，再把亮度拉回中间区间，
/// 避免整页配色被一张高对比壁纸带偏。
int? seedFromRgba(Uint8List rgba) {
  final bins = <int, _ColorBin>{};
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final a = rgba[i + 3];
    if (a < 200) continue;
    final r = rgba[i];
    final g = rgba[i + 1];
    final b = rgba[i + 2];
    final luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
    final saturation = _saturation(r, g, b);
    if (luminance < .10 || luminance > .94 || saturation < .16) continue;
    final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
    final bin = bins.putIfAbsent(key, _ColorBin.new);
    bin.count++;
    bin.r += r;
    bin.g += g;
    bin.b += b;
    bin.saturation += saturation;
  }
  if (bins.isEmpty) return null;

  _ColorBin? best;
  var bestScore = 0.0;
  for (final bin in bins.values) {
    final score = bin.count * (.35 + bin.meanSaturation);
    if (score > bestScore) {
      bestScore = score;
      best = bin;
    }
  }
  if (best == null) return null;

  return _tuneLuminance(
    best.r ~/ best.count,
    best.g ~/ best.count,
    best.b ~/ best.count,
  );
}

class _ColorBin {
  int count = 0;
  int r = 0;
  int g = 0;
  int b = 0;
  double saturation = 0;

  double get meanSaturation => count == 0 ? 0 : saturation / count;
}

double _saturation(int r, int g, int b) {
  final max = r > g ? (r > b ? r : b) : (g > b ? g : b);
  final min = r < g ? (r < b ? r : b) : (g < b ? g : b);
  if (max == 0) return 0;
  return (max - min) / max;
}

/// 把亮度拉回 0.32~0.62：太暗/太亮的 seed 生成的 M3 方案会整体偏黑或偏白。
int _tuneLuminance(int r, int g, int b) {
  final luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  var factor = 1.0;
  if (luminance < .32 && luminance > 0) {
    factor = .32 / luminance;
  } else if (luminance > .62) {
    factor = .62 / luminance;
  }
  int channel(int value) => (value * factor).round().clamp(0, 255);
  return 0xFF000000 | (channel(r) << 16) | (channel(g) << 8) | channel(b);
}

/// Windows 的当前壁纸：优先用系统转码后的 JPEG（幻灯片/纯色也能拿到一帧），
/// 再退回旧式的 `Wallpaper` 注册表值指向的原图。
Future<Uint8List?> _wallpaperBytes() async {
  if (!Platform.isWindows) return null;
  final appData = Platform.environment['APPDATA'];
  final candidates = <String>[
    if (appData != null)
      '$appData${Platform.pathSeparator}Microsoft'
          '${Platform.pathSeparator}Windows${Platform.pathSeparator}Themes'
          '${Platform.pathSeparator}TranscodedWallpaper',
    if (appData != null)
      '$appData${Platform.pathSeparator}Microsoft'
          '${Platform.pathSeparator}Windows${Platform.pathSeparator}Themes'
          '${Platform.pathSeparator}CachedFiles',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (await file.exists()) {
      try {
        return await file.readAsBytes();
      } catch (_) {
        // 文件被系统占用时继续找下一个来源
      }
    }
    final dir = Directory(path);
    if (await dir.exists()) {
      final files =
          await dir.list().where((e) => e is File).cast<File>().toList();
      files.sort((a, b) => b.path.compareTo(a.path));
      for (final f in files) {
        try {
          return await f.readAsBytes();
        } catch (_) {
          continue;
        }
      }
    }
  }
  return null;
}
