import 'package:flutter_test/flutter_test.dart';
import 'package:little_us/together/together_catalog.dart';

void main() {
  test('six initial project templates and bonus pet experience have valid costs', () {
    expect(togetherTemplates.length, 7);
    expect(togetherTemplates.map((t) => t.id).toSet().length, 7);
    expect(togetherTemplates.where((t) => t.dateKit).length, 3);
    for (final t in togetherTemplates) {
      expect(t.hearts, greaterThan(0));
      expect(t.hearts, lessThanOrEqualTo(400));
      expect(togetherTemplate(t.id)?.hearts, t.hearts);
    }
  });
  test('all date kits require exactly three valid selections', () {
    for (final entry in togetherDateQuestions.entries) {
      expect(entry.value.length, 3);
      final good = {for (final q in entry.value) q.key: q.options.first};
      expect(validTogetherDateChoices(entry.key, good), isTrue);
      expect(validTogetherDateChoices(entry.key, {...good, 'extra': 'fake'}), isFalse);
      expect(validTogetherDateChoices(entry.key, {...good, entry.value.first.key: 'Invalid'}), isFalse);
      expect(validTogetherDateChoices(entry.key, {}), isFalse);
    }
  });
  test('gifts are different from free core interactions', () {
    expect(togetherGifts.map((g) => g.price).toList(), [15, 30, 50]);
  });
}
