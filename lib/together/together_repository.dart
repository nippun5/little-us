import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../store.dart';
import 'together_catalog.dart';

/// This is a small feature gateway. Connected balances are ALWAYS changed by
/// PostgreSQL RPCs; the local demo mirrors the same rules but never syncs.
class TogetherSnapshot {
  const TogetherSnapshot({
    required this.projects,
    required this.gifts,
    required this.ledger,
    required this.coins,
  });
  final List<Map<String, dynamic>> projects, gifts, ledger;
  final int coins;
  factory TogetherSnapshot.fromJson(Map<String, dynamic> data) {
    List<Map<String, dynamic>> rows(String key) =>
        (data[key] as List? ?? const [])
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
    return TogetherSnapshot(
      projects: rows('projects'),
      gifts: rows('gifts'),
      ledger: rows('ledger'),
      coins: (data['coins'] as num?)?.toInt() ?? 0,
    );
  }
  Map<String, dynamic>? get active {
    for (final p in projects) {
      if (['proposed', 'funding', 'unlocked'].contains(p['status'])) return p;
    }
    return null;
  }
}

class TogetherRepository {
  TogetherRepository(this.store);
  final AppStore store;
  static const demoKey = 'little_us_together_demo_v1';
  Future<Map<String, dynamic>> _demoState() async {
    final raw = store.prefs.getString(demoKey);
    if (raw == null) return {'projects': [], 'gifts': [], 'ledger': []};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveDemo(Map<String, dynamic> data) async {
    await store.prefs.setString(demoKey, jsonEncode(data));
    await store.persist();
    await store.refresh();
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> data, String key) =>
      (data[key] as List)
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();
  String _stamp() => DateTime.now().toUtc().toIso8601String();

  Future<TogetherSnapshot> load() async {
    if (store.home == null) throw StateError('Open your shared home first.');
    if (!store.demo) {
      final result = await store.client!.rpc('together_get');
      return TogetherSnapshot.fromJson(
          Map<String, dynamic>.from(result as Map));
    }
    final d = await _demoState();
    // In demo mode the balances still live in AppStore's saved home state.
    return TogetherSnapshot.fromJson({...d, 'coins': store.coins});
  }

  Future<void> _rpc(String name, Map<String, dynamic> params) async {
    await store.client!.rpc(name, params: params);
    await store.refresh();
  }

  Future<void> propose(String template, {String? title, int? target}) async {
    if (!store.demo) {
      await _rpc('together_propose', {
        'p_template': template,
        'p_title': title,
        'p_target': target,
      });
      return;
    }
    final d = await _demoState();
    final ps = _list(d, 'projects');
    if (ps.any(
        (p) => ['proposed', 'funding', 'unlocked'].contains(p['status']))) {
      throw StateError('Complete or cancel your current project first.');
    }
    final item = togetherTemplate(template);
    final price = item?.hearts ?? target;
    final name = item?.title ?? title?.trim();
    if (price == null ||
        price < 1 ||
        price > 400 ||
        (template == 'wish' && ![150, 250, 400].contains(price)) ||
        name == null ||
        name.length < 3 ||
        name.length > 60) {
      throw StateError('Choose a valid project and target.');
    }
    ps.insert(0, {
      'id': _newId(),
      'template': template,
      'title': name,
      'price': price,
      'funded': 0,
      'status': 'proposed',
      'proposed_by_me': true,
      'approved_by_me': false,
      'created_at': _stamp(),
      'my_vote': null,
      'partner_vote': null,
      'partner_voted': false,
      'my_done': false,
      'partner_done': false,
      'me_contributed': 0,
      'partner_contributed': 0,
    });
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> decide(String id, bool approve) async {
    if (!store.demo) {
      await _rpc('together_decide', {'p_id': id, 'p_approve': approve});
      return;
    }
    throw StateError('In demo mode, use Simulate partner decision.');
  }

  Future<void> simulatePartnerDecision(String id, bool approve) async {
    if (!store.demo) throw StateError('Only available in demo mode.');
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if (p['status'] != 'proposed')
      throw StateError('Proposal already decided.');
    p['status'] = approve ? 'funding' : 'declined';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> cancel(String id) async {
    if (!store.demo) {
      await _rpc('together_cancel', {'p_id': id});
      return;
    }
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if ((p['funded'] as num) != 0 ||
        !['proposed', 'funding'].contains(p['status'])) {
      throw StateError('Cannot cancel a funded project.');
    }
    p['status'] = 'cancelled';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> contribute(String id, int amount) async {
    if (!store.demo) {
      await _rpc('together_contribute', {'p_id': id, 'p_amount': amount});
      return;
    }
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    final remaining = (p['price'] as int) - (p['funded'] as int);
    if (p['status'] != 'funding' ||
        amount < 1 ||
        amount > remaining ||
        amount > store.coins) {
      throw StateError('Not enough hearts or project is not ready.');
    }
    store.home!['coins'] = store.coins - amount;
    p['funded'] = (p['funded'] as int) + amount;
    p['me_contributed'] = (p['me_contributed'] as int) + amount;
    if (p['funded'] == p['price']) p['status'] = 'unlocked';
    d['projects'] = ps;
    final history = _list(d, 'ledger');
    history.insert(0, {
      'id': _newId(),
      'kind': 'contribution',
      'label': p['title'],
      'amount': amount,
      'mine': true,
      'created_at': _stamp()
    });
    d['ledger'] = history;
    await _saveDemo(d);
  }

  Future<void> vote(String id, Map<String, String> choices) async {
    if (!store.demo) {
      await _rpc('together_vote', {'p_id': id, 'p_choices': choices});
      return;
    }
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if (p['status'] != 'unlocked' ||
        p['my_vote'] != null ||
        !validTogetherDateChoices(p['template'] as String, choices)) {
      throw StateError('Choices are invalid or already submitted.');
    }
    p['my_vote'] = choices;
    if (p['partner_voted'] == true) p['status'] = 'completed';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> simulatePartnerVote(String id) async {
    if (!store.demo) throw StateError('Demo only.');
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if (p['status'] != 'unlocked' || p['partner_voted'] == true) {
      throw StateError('Partner already played, or kit is locked.');
    }
    final qs = togetherDateQuestions[p['template']] ?? const <TogetherChoice>[];
    if (qs.isEmpty) throw StateError('Not a date kit.');
    p['partner_vote'] = {for (final q in qs) q.key: q.options.last};
    p['partner_voted'] = true;
    if (p['my_vote'] != null) p['status'] = 'completed';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> finish(String id) async {
    if (!store.demo) {
      await _rpc('together_finish', {'p_id': id});
      return;
    }
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if (p['status'] != 'unlocked' ||
        togetherDateQuestions.containsKey(p['template'])) {
      throw StateError('Not a funded wishlist goal.');
    }
    p['my_done'] = true;
    if (p['partner_done'] == true) p['status'] = 'completed';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> simulatePartnerFinish(String id) async {
    if (!store.demo) throw StateError('Demo only.');
    final d = await _demoState();
    final ps = _list(d, 'projects');
    final p = ps.firstWhere((p) => p['id'] == id);
    if (p['status'] != 'unlocked' ||
        togetherDateQuestions.containsKey(p['template'])) {
      throw StateError('Not a funded wishlist goal.');
    }
    p['partner_done'] = true;
    if (p['my_done'] == true) p['status'] = 'completed';
    d['projects'] = ps;
    await _saveDemo(d);
  }

  Future<void> sendGift(String kind) async {
    if (!store.demo) {
      await _rpc('together_send_gift', {'p_kind': kind});
      return;
    }
    final gift = togetherGift(kind);
    if (gift == null || gift.price > store.coins) {
      throw StateError('Not enough hearts or unknown gift.');
    }
    final d = await _demoState();
    final recent = _list(d, 'gifts').where((g) => g['mine'] == true).length;
    if (recent >= 5) throw StateError('Demo gift limit reached.');
    store.home!['coins'] = store.coins - gift.price;
    final gifts = _list(d, 'gifts');
    gifts.insert(0, {
      'id': _newId(),
      'kind': kind,
      'mine': true,
      'opened': false,
      'created_at': _stamp()
    });
    d['gifts'] = gifts;
    final history = _list(d, 'ledger');
    history.insert(0, {
      'id': _newId(),
      'kind': 'gift',
      'label': 'A little surprise',
      'amount': gift.price,
      'mine': true,
      'created_at': _stamp()
    });
    d['ledger'] = history;
    await _saveDemo(d);
  }

  Future<void> demoReceiveGift() async {
    if (!store.demo) throw StateError('Demo only.');
    final d = await _demoState();
    final gifts = _list(d, 'gifts');
    gifts.insert(0, {
      'id': _newId(),
      'kind': null,
      'mine': false,
      'demo_kind': 'hug',
      'opened': false,
      'created_at': _stamp()
    });
    d['gifts'] = gifts;
    await _saveDemo(d);
  }

  Future<void> openGift(String id) async {
    if (!store.demo) {
      await _rpc('together_open_gift', {'p_id': id});
      return;
    }
    final d = await _demoState();
    final gifts = _list(d, 'gifts');
    final gift = gifts.firstWhere((g) => g['id'] == id);
    if (gift['mine'] == true || gift['opened'] == true) {
      throw StateError('Gift cannot be opened.');
    }
    gift['opened'] = true;
    gift['kind'] = gift['demo_kind'] ?? 'hug';
    d['gifts'] = gifts;
    await _saveDemo(d);
  }
}
