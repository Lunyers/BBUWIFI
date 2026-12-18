import 'package:bbuwifi/core/portal/login_outcome.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('五个分支互斥，switch 必须穷尽', () {
    const outcomes = <LoginOutcome>[
      LoginSuccess(),
      RebindRequired(info: '是否换绑？', url: '/rebind'),
      RedirectRequired(url: '/next', message: '请跳转'),
      AlreadyOnline(),
      LoginFailed(message: '认证失败', resultCode: '152'),
    ];

    final labels = outcomes.map((outcome) {
      return switch (outcome) {
        LoginSuccess() => 'success',
        RebindRequired() => 'rebind',
        RedirectRequired() => 'redirect',
        AlreadyOnline() => 'online',
        LoginFailed() => 'failed',
      };
    }).toList();

    expect(
      labels,
      <String>['success', 'rebind', 'redirect', 'online', 'failed'],
    );
    expect(outcomes.where((outcome) => outcome.success), hasLength(1));
  });

  test('成功分支携带在线时长', () {
    const outcome = LoginSuccess(onlineDuration: '01:02:03');
    expect(outcome.success, isTrue);
    expect(outcome.onlineDuration, '01:02:03');
    expect(outcome.message, '认证成功，当前在线时长 01:02:03');
  });

  test('换绑与跳转分支保留服务器数据', () {
    const rebind = RebindRequired(info: '确认换绑', url: '/rebind');
    expect(rebind.message, '确认换绑');
    expect(rebind.url, '/rebind');

    const redirect = RedirectRequired(url: '/next', message: '跳转');
    expect(redirect.message, '跳转');
    expect(redirect.url, '/next');
  });
}
