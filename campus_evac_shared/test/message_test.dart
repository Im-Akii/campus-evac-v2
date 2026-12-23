import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  test('a message becomes one tidy line', () {
    expect(tidyMessage('  PC-02 is\n\tbusy  '), 'PC-02 is busy');
    expect(tidyMessage(' \n\u0000 '), '');
  });

  test('a long message is cut, but never in the middle of an emoji', () {
    expect(tidyMessage('a' * 5000).length, maxMessageLength);
    final cut = tidyMessage('${'a' * (maxMessageLength - 1)}😀');
    expect(cut, 'a' * (maxMessageLength - 1));
  });
}
