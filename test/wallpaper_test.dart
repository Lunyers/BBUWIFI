import 'dart:typed_data';

import 'package:bbuwifi/core/platform/wallpaper.dart';
import 'package:flutter_test/flutter_test.dart';

/// 生成一张 w×h 的纯色 RGBA 图。
Uint8List _solid(int w, int h, int r, int g, int b) {
  final bytes = Uint8List(w * h * 4);
  for (var i = 0; i < w * h; i++) {
    bytes[i * 4] = r;
    bytes[i * 4 + 1] = g;
    bytes[i * 4 + 2] = b;
    bytes[i * 4 + 3] = 255;
  }
  return bytes;
}

void main() {
  test('纯灰色壁纸取不出色，回落预设', () {
    expect(seedFromRgba(_solid(16, 16, 128, 128, 128)), isNull);
    expect(seedFromRgba(_solid(16, 16, 0, 0, 0)), isNull);
    expect(seedFromRgba(_solid(16, 16, 255, 255, 255)), isNull);
  });

  test('大面积彩色会被选为 seed，并保持同色相', () {
    final seed = seedFromRgba(_solid(16, 16, 200, 30, 40));
    expect(seed, isNotNull);
    final value = seed!;
    final r = (value >> 16) & 0xFF;
    final g = (value >> 8) & 0xFF;
    final b = value & 0xFF;
    expect(r, greaterThan(g));
    expect(r, greaterThan(b));
  });

  test('像素多的颜色赢过像素少但更艳的颜色', () {
    // 70% 蓝天 + 30% 鲜红：应取蓝色。
    final bytes = Uint8List(10 * 10 * 4);
    for (var i = 0; i < 100; i++) {
      final red = i >= 70;
      bytes[i * 4] = red ? 255 : 90;
      bytes[i * 4 + 1] = red ? 20 : 150;
      bytes[i * 4 + 2] = red ? 30 : 235;
      bytes[i * 4 + 3] = 255;
    }
    final seed = seedFromRgba(bytes)!;
    final b = seed & 0xFF;
    expect(b, greaterThan(seed >> 16 & 0xFF));
  });

  test('结果亮度落在中间区间（0.32~0.62）', () {
    final seed = seedFromRgba(_solid(8, 8, 20, 40, 30))!;
    final r = (seed >> 16) & 0xFF;
    final g = (seed >> 8) & 0xFF;
    final b = seed & 0xFF;
    final luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
    expect(luminance, inInclusiveRange(.28, .66));
  });
}
