import 'package:flutter_test/flutter_test.dart';

import 'milestone.dart';

void main() {
  test('reaching the milestone exactly counts as reached', () {
    expect(reachedMilestone(100, 100), isTrue);
  });
}
