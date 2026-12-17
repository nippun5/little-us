import 'dart:collection';

/// Rules used by the local demo and by unit tests.
/// Real matches additionally validate every move inside PostgreSQL.
class WordBridgeRules {
  static const costPerMove = 3;
  static const initialBudgets = [30, 45, 60, 90];
  static const extensionBudgets = [45, 60, 90, 120, 180, 240, 300];
  static const levels = ['mixed', 'easy', 'medium', 'hard'];

  static int differences(String a, String b) {
    if (a.length != b.length) return -1;
    var changes = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) changes++;
    }
    return changes;
  }

  static bool isMove(String oldWord, String newWord, Set<String> words) =>
      differences(oldWord.toLowerCase(), newWord.toLowerCase()) == 1 &&
      words.contains(newWord.toLowerCase());

  /// Breadth-first-search shortest path for demo simulation and validation.
  /// Server puzzles are precomputed using the Python generator.
  static List<String> shortestPath(
      Set<String> words, String start, String destination) {
    if (!words.contains(start) ||
        !words.contains(destination) ||
        start.length != destination.length) return [];
    if (start == destination) return [start];
    final queue = Queue<String>()..add(start);
    final parent = <String, String?>{start: null};
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      for (var i = 0; i < current.length; i++) {
        for (var code = 97; code <= 122; code++) {
          final word = '${current.substring(0, i)}'
              '${String.fromCharCode(code)}${current.substring(i + 1)}';
          if (!words.contains(word) || parent.containsKey(word)) continue;
          parent[word] = current;
          if (word == destination) {
            final path = <String>[];
            String? currentPath = word;
            while (currentPath != null) {
              path.add(currentPath);
              currentPath = parent[currentPath];
            }
            return path.reversed.toList();
          }
          queue.add(word);
        }
      }
    }
    return [];
  }
}
