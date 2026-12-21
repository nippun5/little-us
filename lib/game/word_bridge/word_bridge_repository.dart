import 'dart:convert';

import 'package:flutter/services.dart';

import '../../store.dart';
import 'word_bridge_rules.dart';

class WordBridgeState {
  WordBridgeState(Map<String, dynamic> data) : data = data;
  final Map<String, dynamic> data;

  String get id => data['id'].toString();
  String get status => data['status'] as String? ?? 'proposed';
  String get start => data['start'] as String? ?? '';
  String get destination => data['destination'] as String? ?? '';
  String get currentWord => data['current_word'] as String? ?? '';
  String get difficulty => data['difficulty'] as String? ?? 'easy';
  String get requestedMode => data['mode'] as String? ?? 'mixed';
  bool get myReady => data['my_ready'] == true;
  bool get partnerReady => data['partner_ready'] == true;
  bool get isProposer => data['is_proposer'] == true;
  bool get myTurn => data['your_turn'] == true;
  bool get partnerOnline => data['partner_online'] == true;
  bool get budgetRequestedByMe => data['budget_requested_by_me'] == true;
  int get count => (data['moves_count'] as num?)?.toInt() ?? 0;
  int get spent => (data['spent'] as num?)?.toInt() ?? 0;
  int get budget => (data['budget'] as num?)?.toInt() ?? 30;
  int get coins => (data['coins'] as num?)?.toInt() ?? 0;
  int get minMoves => (data['minimum_moves'] as num?)?.toInt() ?? 1;
  int? get proposedBudget => (data['requested_budget'] as num?)?.toInt();
  List<Map<String, dynamic>> get moves =>
      (data['moves'] as List<dynamic>? ?? [])
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
  List<String> get solution =>
      (data['solution'] as List<dynamic>? ?? []).map((e) => '$e').toList();
}

/// Authenticated mode calls only server-side RPCs. Demo mode is device-local.
class WordBridgeRepository {
  WordBridgeRepository(this.store);
  final AppStore store;
  static const demoKey = 'little_us_word_bridge_demo_v1';
  static const assetWords = 'assets/word_bridge_words.txt';
  Set<String>? _demoWords;

  Future<Set<String>> _words() async {
    if (_demoWords != null) return _demoWords!;
    final raw = await rootBundle.loadString(assetWords);
    _demoWords = raw
        .split('\n')
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty && !w.startsWith('#'))
        .toSet();
    return _demoWords!;
  }

  Future<Map<String, dynamic>?> _readDemo() async {
    final raw = store.prefs.getString(demoKey);
    if (raw == null) return null;
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveDemo(Map<String, dynamic> value) async {
    await store.prefs.setString(demoKey, jsonEncode(value));
    await store.persist();
    store.notifyListeners();
  }

  Future<WordBridgeState?> get() async {
    if (store.demo) {
      final d = await _readDemo();
      if (d == null) return null;
      d['coins'] = store.coins;
      return WordBridgeState(d);
    }
    if (store.client == null || !store.paired) return null;
    final raw = await store.client!.rpc('wb_get');
    if (raw == null) return null;
    return WordBridgeState(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> create(String mode, int budget) async {
    if (!WordBridgeRules.levels.contains(mode) ||
        !WordBridgeRules.initialBudgets.contains(budget)) {
      throw const FormatException('Choose a valid difficulty and heart budget');
    }
    if (store.demo) {
      final existing = await _readDemo();
      if (existing != null &&
          (existing['status'] == 'proposed' ||
              existing['status'] == 'active')) {
        throw const FormatException('Finish the current Word Bridge first');
      }
      final chosen = mode == 'mixed' ? 'medium' : mode;
      final path = switch (chosen) {
        'easy' => ['cat', 'cot', 'lot', 'log', 'dog'],
        'hard' => [
            'plain',
            'plait',
            'plant',
            'plane',
            'plate',
            'slate',
            'state',
            'stage'
          ],
        _ => ['cook', 'rook', 'rock', 'rick', 'rich'],
      };
      final words = await _words();
      if (path.any((w) => !words.contains(w))) {
        throw const FormatException('Demo word list was not installed');
      }
      final shortest =
          WordBridgeRules.shortestPath(words, path.first, path.last);
      await _saveDemo(<String, dynamic>{
        'id': 'demo-${DateTime.now().microsecondsSinceEpoch}',
        'start': path.first,
        'destination': path.last,
        'current_word': path.first,
        'mode': mode,
        'difficulty': chosen,
        'status': 'proposed',
        'is_proposer': true,
        'my_ready': true,
        'partner_ready': false,
        'your_turn': true,
        'partner_online': false,
        'minimum_moves': shortest.length - 1,
        'solution': null,
        'demo_path': path,
        'moves': <dynamic>[],
        'moves_count': 0,
        'spent': 0,
        'budget': budget,
        'requested_budget': null,
        'budget_requested_by_me': false,
      });
      return;
    }
    await store.client!.rpc('wb_create', params: {
      'p_mode': mode,
      'p_budget': budget,
    });
  }

  Future<void> accept(String id, {required bool agree}) async {
    if (store.demo) {
      final d = (await _readDemo())!;
      if (d['id'] != id || d['status'] != 'proposed') return;
      d['partner_ready'] = agree;
      d['status'] = agree ? 'active' : 'cancelled';
      await _saveDemo(d);
      return;
    }
    await store.client!.rpc('wb_accept', params: {
      'p_game': id,
      'p_accept': agree,
    });
  }

  Future<void> move(WordBridgeState state, String nextWord,
      {bool simulatedPartner = false}) async {
    if (store.demo) {
      final d = (await _readDemo())!;
      if (d['id'] != state.id || d['status'] != 'active') {
        throw const FormatException('No active match');
      }
      final mine = d['your_turn'] == true;
      if (mine == simulatedPartner) {
        throw const FormatException('It is not that player\'s turn');
      }
      final old = d['current_word'] as String;
      final next = nextWord.trim().toLowerCase();
      final words = await _words();
      if (!WordBridgeRules.isMove(old, next, words)) {
        throw const FormatException(
            'Change exactly one letter to an approved word');
      }
      if (next == d['start'] ||
          (d['moves'] as List).any((m) => m['to'] == next)) {
        throw const FormatException('This word has already been used');
      }
      if ((d['spent'] as int) + 3 > (d['budget'] as int)) {
        throw const FormatException(
            'Heart budget reached; request an extension');
      }
      if (store.coins < 3) {
        throw const FormatException('You need three shared hearts for a move');
      }
      store.home!['coins'] = store.coins - 3;
      final count = d['moves_count'] as int;
      (d['moves'] as List).add(<String, dynamic>{
        'number': count + 1,
        'from': old,
        'to': next,
        'mine': !simulatedPartner,
        'cost': 3,
      });
      d['current_word'] = next;
      d['moves_count'] = count + 1;
      d['spent'] = (d['spent'] as int) + 3;
      d['your_turn'] = simulatedPartner;
      if (next == d['destination']) {
        d['status'] = 'finished';
        // Show the actual shortest path, even if the couple took a detour.
        d['solution'] = WordBridgeRules.shortestPath(
            words, d['start'] as String, d['destination'] as String);
      }
      await _saveDemo(d);
      return;
    }
    if (simulatedPartner) {
      throw const FormatException('Simulated partners are demo-only');
    }
    await store.client!.rpc('wb_move', params: {
      'p_game': state.id,
      'p_word': nextWord.toLowerCase(),
      'p_expected_move': state.count,
    });
  }

  Future<void> simulatePartner(WordBridgeState state) async {
    if (!store.demo || state.myTurn) return;
    final words = await _words();
    final path = WordBridgeRules.shortestPath(
        words, state.currentWord, state.destination);
    if (path.length < 2) {
      throw const FormatException(
          'No route from this word. End this demo to try again');
    }
    await move(state, path[1], simulatedPartner: true);
  }

  Future<void> requestBudget(String id, int total) async {
    if (store.demo) {
      final d = (await _readDemo())!;
      if (d['id'] != id ||
          d['status'] != 'active' ||
          d['requested_budget'] != null ||
          total <= (d['budget'] as int) ||
          total > 300 ||
          total % 3 != 0) {
        throw const FormatException('Invalid heart budget extension');
      }
      d['requested_budget'] = total;
      d['budget_requested_by_me'] = true;
      await _saveDemo(d);
      return;
    }
    await store.client!.rpc('wb_request_budget', params: {
      'p_game': id,
      'p_new_budget': total,
    });
  }

  Future<void> acceptBudget(String id, {required bool agree}) async {
    if (store.demo) {
      final d = (await _readDemo())!;
      if (d['id'] != id || d['requested_budget'] == null) return;
      if (agree) d['budget'] = d['requested_budget'];
      d['requested_budget'] = null;
      d['budget_requested_by_me'] = false;
      await _saveDemo(d);
      return;
    }
    await store.client!.rpc('wb_accept_budget', params: {
      'p_game': id,
      'p_accept': agree,
    });
  }

  Future<void> cancel(String id) async {
    if (store.demo) {
      final d = (await _readDemo())!;
      if (d['id'] == id) {
        d['status'] = 'cancelled';
        await _saveDemo(d);
      }
      return;
    }
    await store.client!.rpc('wb_cancel', params: {'p_game': id});
  }

  Future<void> ping(String id) async {
    if (store.demo || store.client == null) return;
    await store.client!.rpc('wb_heartbeat', params: {'p_game': id});
  }
}
