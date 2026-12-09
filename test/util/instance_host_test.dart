import 'package:aria/util/instance_host.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes instance host like Tempura', () {
    expect(normalizeInstanceHost(' Example.COM. '), 'example.com');
    expect(normalizeInstanceHost('例え.test'), 'xn--r8jz45g.test');
  });

  test('matches only the normalized blocked host exactly', () {
    const blockedInstances = ['example.com', 'xn--3-pfuzbe6htf.test'];

    expect(isBlockedInstanceHost(blockedInstances, 'EXAMPLE.com.'), isTrue);
    expect(isBlockedInstanceHost(blockedInstances, 'sub.example.com'), isFalse);
  });
}
