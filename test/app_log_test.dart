import 'package:bbuwifi/common/app_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(AppLog.clear);

  test('日志按级别与标签格式化，并保留最近条目', () {
    AppLog.info('auth', '开始认证');
    AppLog.warn('auth', '认证中断');

    expect(AppLog.entries, <String>[
      '[I][auth] 开始认证',
      '[W][auth] 认证中断',
    ]);
  });

  test('超过容量时丢弃最旧的条目', () {
    for (var i = 0; i < 210; i++) {
      AppLog.info('t', '$i');
    }

    expect(AppLog.entries, hasLength(200));
    expect(AppLog.entries.first, '[I][t] 10');
    expect(AppLog.entries.last, '[I][t] 209');
  });
}
