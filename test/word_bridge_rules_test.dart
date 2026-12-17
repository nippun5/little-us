import 'package:flutter_test/flutter_test.dart';
import 'package:little_us/game/word_bridge/word_bridge_rules.dart';

void main() {
  test('Only exactly one changed letter counts', () {
    expect(WordBridgeRules.differences('cook', 'rook'), 1);
    expect(WordBridgeRules.differences('cook', 'root'), 2);
    expect(WordBridgeRules.differences('cook', 'cook'), 0);
    expect(WordBridgeRules.differences('cat', 'cater'), -1);
  });

  test('Checks dictionary membership', () {
    const words = {'cook', 'rook', 'rock', 'rick', 'rich'};
    expect(WordBridgeRules.isMove('cook', 'rook', words), isTrue);
    expect(WordBridgeRules.isMove('cook', 'r00k', words), isFalse);
    expect(WordBridgeRules.isMove('cook', 'root', words), isFalse);
  });

  test('BFS finds the minimum four-move route', () {
    const words = {'cook', 'rook', 'rock', 'rick', 'rich'};
    expect(WordBridgeRules.shortestPath(words, 'cook', 'rich'),
        ['cook', 'rook', 'rock', 'rick', 'rich']);
    expect(
        (WordBridgeRules.shortestPath(words, 'cook', 'rich').length - 1) *
            WordBridgeRules.costPerMove,
        12);
  });

  test('No solution when destination is disconnected', () {
    expect(WordBridgeRules.shortestPath({'cat', 'cot', 'dog'}, 'cat', 'dog'),
        isEmpty);
  });
}
