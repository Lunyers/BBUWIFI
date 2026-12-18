import 'package:bbuwifi/common/cancel_token.dart';
import 'package:bbuwifi/common/errors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cancel 幂等：回调只执行一次', () {
    final token = CancelToken();
    var calls = 0;
    token.onCancel(() => calls++);

    token.cancel();
    token.cancel();

    expect(token.isCancelled, isTrue);
    expect(calls, 1);
  });

  test('取消后注册的回调立即执行', () {
    final token = CancelToken()..cancel();
    var calls = 0;
    token.onCancel(() => calls++);
    expect(calls, 1);
  });

  test('未取消时 throwIfCancelled 放行，取消后抛出认证中止', () {
    final token = CancelToken();
    expect(token.throwIfCancelled, returnsNormally);

    token.cancel();
    expect(
      token.throwIfCancelled,
      throwsA(isA<AuthCancelledException>()),
    );
  });
}
