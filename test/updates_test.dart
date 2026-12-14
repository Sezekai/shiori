import 'package:flutter_test/flutter_test.dart';
import 'package:shiori/core/updates.dart';

void main() {
  test('compares versions', () {
    expect(Updates.isNewer('1.5.0', '1.4.0'), isTrue);
    expect(Updates.isNewer('v1.10.0', '1.9.2'), isTrue);
    expect(Updates.isNewer('1.4.0', '1.4.0'), isFalse);
    expect(Updates.isNewer('1.3.9', '1.4.0'), isFalse);
    expect(Updates.isNewer('2.0.0', 'dev'), isFalse);
  });
}
