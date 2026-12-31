import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/updates.dart';

void main() {
  test('newer versions are recognised', () {
    expect(Updates.isNewer('0.1.3', '0.1.2'), isTrue);
    expect(Updates.isNewer('0.2.0', '0.1.9'), isTrue);
    expect(Updates.isNewer('1.0.0', '0.10.10'), isTrue);
    expect(Updates.isNewer('0.1.10', '0.1.9'), isTrue);
  });

  test('same or older versions are not', () {
    expect(Updates.isNewer('0.1.2', '0.1.2'), isFalse);
    expect(Updates.isNewer('0.1.1', '0.1.2'), isFalse);
    expect(Updates.isNewer('0.9.9', '1.0.0'), isFalse);
  });

  test('test versions hear about the final version, and are never offered', () {
    expect(Updates.isNewer('0.3.1', '0.3.1-beta.1'), isTrue);
    expect(Updates.isNewer('0.4.0', '0.3.1-beta.1'), isTrue);
    expect(Updates.isNewer('0.3.0', '0.3.1-beta.1'), isFalse);
    expect(Updates.isNewer('0.3.1-beta.2', '0.3.1-beta.1'), isFalse);
    expect(Updates.isNewer('0.3.1-beta.1', '0.3.0'), isFalse);
  });

  test('unparseable versions are never newer', () {
    expect(Updates.isNewer('latest', '0.1.2'), isFalse);
    expect(Updates.isNewer('0.1.3', ''), isFalse);
    expect(Updates.isNewer('0.1.3-beta', '0.1.2'), isFalse);
  });
}
