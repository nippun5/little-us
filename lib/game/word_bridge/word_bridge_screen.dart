import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../store.dart';
import 'word_bridge_repository.dart';
import 'word_bridge_rules.dart';

/// Real-time-first cooperative word ladder: alternating turns, 3 shared hearts
/// per successful move, with durable asynchronous continuation.
class WordBridgeScreen extends StatefulWidget {
  const WordBridgeScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<WordBridgeScreen> createState() => _WordBridgeScreenState();
}

class _WordBridgeScreenState extends State<WordBridgeScreen>
    with WidgetsBindingObserver {
  static const _ink = Color(0xFF493A50);
  static const _muted = Color(0xFF796D7E);
  static const _pink = Color(0xFFFCE8ED);
  static const _lilac = Color(0xFFF0EAFB);
  static const _mint = Color(0xFFE6F5EB);

  late final WordBridgeRepository _repo = WordBridgeRepository(widget.store);
  final _word = TextEditingController();
  Timer? _poll;
  Timer? _heartbeat;
  RealtimeChannel? _channel;
  String? _channelId;
  WordBridgeState? _state;
  bool _busy = false;
  bool _fetching = false;
  bool _newGameSetup = false;
  String? _error;
  String? _lastWord;
  String _mode = 'mixed';
  int _budget = 45;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(
        const Duration(seconds: 2), (_) => unawaited(_refresh()));
    _heartbeat =
        Timer.periodic(const Duration(seconds: 10), (_) => unawaited(_ping()));
    unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
      unawaited(_ping());
    }
  }

  Future<void> _ping() async {
    final state = _state;
    if (!mounted ||
        state == null ||
        widget.store.demo ||
        state.status != 'active' && state.status != 'proposed') return;
    try {
      await _repo.ping(state.id);
    } catch (_) {
      // Offline mode: the turn remains stored for when connectivity returns.
    }
  }

  Future<void> _subscribe(String id) async {
    final client = widget.store.client;
    if (client == null || widget.store.demo || _channelId == id) return;
    final old = _channel;
    _channel = null;
    _channelId = id;
    if (old != null) await client.removeChannel(old);
    if (!mounted) return;
    final channel = client.channel('word-bridge:$id',
        opts: const RealtimeChannelConfig(private: true));
    _channel = channel;
    channel
        .onBroadcast(event: 'changed', callback: (_) => unawaited(_refresh()))
        .subscribe();
  }

  Future<void> _wakePartner() async {
    try {
      await _channel?.sendBroadcastMessage(
          event: 'changed', payload: <String, dynamic>{'refresh': true});
    } catch (_) {
      // Polling is the fallback when the Realtime channel is unavailable.
    }
  }

  Future<void> _refresh() async {
    if (!mounted || _fetching) return;
    _fetching = true;
    try {
      final next = await _repo.get();
      if (!mounted) return;
      if (next != null &&
          (next.currentWord != _lastWord || next.id != _state?.id)) {
        _lastWord = next.currentWord;
        _word.text = next.currentWord.toUpperCase();
      }
      setState(() {
        _state = next;
        _error = null;
      });
      if (next != null &&
          (next.status == 'active' || next.status == 'proposed')) {
        if (_channelId != next.id) unawaited(_subscribe(next.id));
        unawaited(_ping());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is PostgrestException
            ? error.message
            : 'Unable to refresh Word Bridge. Check your connection.');
      }
    } finally {
      _fetching = false;
    }
  }

  Future<void> _act(Future<void> Function() action,
      {bool refreshHearts = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (refreshHearts && !widget.store.demo) await widget.store.refresh();
      await _wakePartner();
      await _refresh();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is PostgrestException
            ? error.message
            : error is FormatException
                ? error.message
                : 'Could not complete the action. Check your connection and retry.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _letterPicker(WordBridgeState s, int index) async {
    if (_busy || !s.myTurn || s.status != 'active') return;
    final previous = _word.text.toLowerCase();
    final current =
        previous.length == s.currentWord.length ? previous : s.currentWord;
    final letter = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Choose one letter',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 14),
            SizedBox(
                height: 238,
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 5,
                      crossAxisSpacing: 5,
                      childAspectRatio: 1.05),
                  itemCount: 26,
                  itemBuilder: (context, i) => OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () =>
                        Navigator.pop(context, String.fromCharCode(97 + i)),
                    child: Text(String.fromCharCode(65 + i)),
                  ),
                )),
          ]),
        ),
      ),
    );
    if (letter == null || !mounted) return;
    final changed = '${current.substring(0, index)}$letter'
        '${current.substring(index + 1)}';
    setState(() => _word.text = changed.toUpperCase());
  }

  void _submit() {
    final s = _state;
    if (s == null) return;
    final value = _word.text.trim().toLowerCase();
    if (WordBridgeRules.differences(s.currentWord, value) != 1) {
      setState(() => _error = 'Tap one letter to change it, then submit.');
      return;
    }
    _act(() => _repo.move(s, value), refreshHearts: true);
  }

  Future<void> _confirmCancel(WordBridgeState s) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('End this Word Bridge?'),
              content: Text(s.spent == 0
                  ? 'Both partners can start a fresh puzzle afterward.'
                  : 'The ${s.spent} hearts already spent will not be refunded.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep playing')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('End game')),
              ],
            ));
    if (yes == true && mounted) _act(() => _repo.cancel(s.id));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _heartbeat?.cancel();
    _word.dispose();
    final client = widget.store.client;
    final channel = _channel;
    if (client != null && channel != null)
      unawaited(client.removeChannel(channel));
    super.dispose();
  }

  Widget _panel(Widget child, {Color color = Colors.white}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFEFE6EC)),
        ),
        child: child,
      );

  Widget _heading(String label) => Text(label,
      style: const TextStyle(
          color: _ink, fontWeight: FontWeight.w800, fontSize: 20));

  Widget _setup() => _panel(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Begin a new Word Bridge'),
        const SizedBox(height: 7),
        const Text(
            'Choose a puzzle, agree on a shared budget, and change one letter per turn.',
            style: TextStyle(color: _muted)),
        const SizedBox(height: 18),
        const Text('Difficulty', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          value: _mode,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(
                value: 'mixed', child: Text('Surprise me — Mixed')),
            DropdownMenuItem(value: 'easy', child: Text('Easy — 3 letters')),
            DropdownMenuItem(
                value: 'medium', child: Text('Medium — 4 letters')),
            DropdownMenuItem(value: 'hard', child: Text('Hard — 5 letters')),
          ],
          onChanged:
              _busy ? null : (value) => setState(() => _mode = value ?? _mode),
        ),
        const SizedBox(height: 15),
        const Text('Maximum hearts you both agree to spend',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          for (final value in WordBridgeRules.initialBudgets)
            ChoiceChip(
                label: Text('$value ♥'),
                selected: _budget == value,
                onSelected:
                    _busy ? null : (_) => setState(() => _budget = value)),
        ]),
        const SizedBox(height: 8),
        const Text(
            'No hearts are charged until a valid move succeeds. Each costs 3 hearts.',
            style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 16),
        SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => _act(() async {
                        await _repo.create(_mode, _budget);
                        if (mounted) setState(() => _newGameSetup = false);
                      }),
              icon: const Icon(Icons.favorite_outline),
              label: const Text('Propose Word Bridge'),
            )),
      ]),
      color: _lilac);

  Widget _lobby(WordBridgeState s) => _panel(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Waiting for both hearts'),
        const SizedBox(height: 8),
        Text('${s.start.toUpperCase()}  →  ${s.destination.toUpperCase()}',
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 23, color: _ink)),
        const SizedBox(height: 8),
        Text(
            '${s.difficulty.toUpperCase()} · ${s.budget} ♥ maximum · 3 ♥ per move'),
        const SizedBox(height: 12),
        Text(s.myReady
            ? 'You are ready. Your partner needs to accept this challenge.'
            : 'Your partner has proposed a puzzle. Do you accept the heart budget?'),
        if (widget.store.demo && s.myReady) ...[
          const SizedBox(height: 14),
          FilledButton(
              onPressed: _busy
                  ? null
                  : () => _act(() => _repo.accept(s.id, agree: true)),
              child: const Text('Demo: simulate partner accepting')),
        ],
        if (!s.myReady) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _act(() => _repo.accept(s.id, agree: true)),
                    child: const Text('Accept & play'))),
            const SizedBox(width: 8),
            OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _act(() => _repo.accept(s.id, agree: false)),
                child: const Text('Decline')),
          ]),
        ],
        const SizedBox(height: 10),
        TextButton.icon(
            onPressed: _busy ? null : () => _confirmCancel(s),
            icon: const Icon(Icons.close),
            label: const Text('Cancel proposal')),
      ]),
      color: _pink);

  Widget _wordTiles(String word,
          {WordBridgeState? state, bool editable = false}) =>
      Wrap(spacing: 7, alignment: WrapAlignment.center, children: [
        for (var i = 0; i < word.length; i++)
          InkWell(
            onTap: editable && state != null
                ? () => _letterPicker(state, i)
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 48,
              height: 53,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: editable ? const Color(0xFFFCE7F0) : _lilac,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: editable
                          ? const Color(0xFFCE8C9E)
                          : const Color(0xFFDDD0ED))),
              child: Text(word[i].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: _ink)),
            ),
          ),
      ]);

  Widget _budgetPanel(WordBridgeState s) => _panel(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Shared heart budget',
              style: TextStyle(fontWeight: FontWeight.w700)),
          Text('${s.spent} / ${s.budget} ♥',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: (s.spent / s.budget).clamp(0, 1).toDouble(),
            backgroundColor: const Color(0xFFF1E6EB),
            color: const Color(0xFFD17692)),
        const SizedBox(height: 8),
        Text('${s.coins} shared hearts currently available',
            style: const TextStyle(color: _muted, fontSize: 12)),
        if (s.proposedBudget != null) ...[
          const SizedBox(height: 10),
          Text('New limit requested: ${s.proposedBudget} hearts.'),
          if (s.budgetRequestedByMe && !widget.store.demo)
            const Text('Waiting for your partner to approve.',
                style: TextStyle(color: _muted)),
          if (!s.budgetRequestedByMe || widget.store.demo) ...[
            const SizedBox(height: 8),
            Row(children: [
              FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _act(() => _repo.acceptBudget(s.id, agree: true)),
                  child: Text(widget.store.demo ? 'Demo: approve' : 'Approve')),
              const SizedBox(width: 8),
              OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () =>
                          _act(() => _repo.acceptBudget(s.id, agree: false)),
                  child: const Text('Decline')),
            ]),
          ],
        ] else if (s.budget < 300) ...[
          const SizedBox(height: 6),
          TextButton.icon(
              onPressed: _busy ? null : () => _requestBudget(s),
              icon: const Icon(Icons.add_circle_outline),
              label: Text(s.spent + 3 > s.budget
                  ? 'Request budget extension to continue'
                  : 'Increase agreed budget')),
        ],
      ]),
      color: _pink);

  Future<void> _requestBudget(WordBridgeState s) async {
    final options =
        WordBridgeRules.extensionBudgets.where((n) => n > s.budget).toList();
    if (options.isEmpty) return;
    final selected = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
              title: const Text('Propose a new total budget'),
              children: [
                for (final value in options)
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, value),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text('$value hearts total'))),
              ],
            ));
    if (selected != null && mounted)
      _act(() => _repo.requestBudget(s.id, selected));
  }

  Widget _playing(WordBridgeState s) => Column(children: [
        _panel(
            Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(s.difficulty.toUpperCase(),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: _muted)),
                Text(s.partnerOnline ? '● Live together' : '◌ Taking turns',
                    style: TextStyle(
                        color:
                            s.partnerOnline ? const Color(0xFF277B4F) : _muted,
                        fontSize: 12)),
              ]),
              const SizedBox(height: 12),
              const Text('START',
                  style: TextStyle(fontSize: 11, color: _muted)),
              const SizedBox(height: 7),
              _wordTiles(s.start),
              const SizedBox(height: 15),
              const Icon(Icons.south_rounded, color: _muted),
              const SizedBox(height: 7),
              const Text('DESTINATION',
                  style: TextStyle(fontSize: 11, color: _muted)),
              const SizedBox(height: 7),
              _wordTiles(s.destination),
            ]),
            color: _mint),
        const SizedBox(height: 12),
        _panel(Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _heading('Current word'),
            Text('${s.count} moves', style: const TextStyle(color: _muted)),
          ]),
          const SizedBox(height: 14),
          _wordTiles(s.currentWord),
          const SizedBox(height: 14),
          Text(
              s.myTurn
                  ? 'Your turn — choose one letter!'
                  : 'Your partner’s turn — come back whenever they move.',
              style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
          if (s.myTurn) ...[
            const SizedBox(height: 12),
            const Text('Tap a tile below to replace its letter.',
                style: TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 10),
            _wordTiles(
                _word.text.length == s.currentWord.length
                    ? _word.text.toLowerCase()
                    : s.currentWord,
                state: s,
                editable: true),
            const SizedBox(height: 13),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                    onPressed: _busy || s.spent + 3 > s.budget || s.coins < 3
                        ? null
                        : _submit,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Submit move · 3 ♥'))),
            if (s.spent + 3 > s.budget)
              const Text(
                  'Your agreed budget is exhausted. Request more hearts below.',
                  style: TextStyle(color: _muted, fontSize: 12)),
          ] else if (widget.store.demo) ...[
            const SizedBox(height: 12),
            FilledButton(
                onPressed: _busy
                    ? null
                    : () => _act(() => _repo.simulatePartner(s),
                        refreshHearts: true),
                child: const Text('Demo: simulate partner’s turn')),
          ],
        ])),
        const SizedBox(height: 12),
        _budgetPanel(s),
        const SizedBox(height: 12),
        _history(s),
        const SizedBox(height: 6),
        TextButton.icon(
            onPressed: _busy ? null : () => _confirmCancel(s),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('End game (no heart refunds)')),
      ]);

  Widget _history(WordBridgeState s) =>
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Our journey'),
        const SizedBox(height: 8),
        if (s.moves.isEmpty)
          const Text('Your first move begins the bridge.',
              style: TextStyle(color: _muted)),
        for (final move in s.moves)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              CircleAvatar(
                  radius: 14,
                  backgroundColor: _lilac,
                  child: Text('${move['number']}',
                      style: const TextStyle(fontSize: 12, color: _ink))),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      '${(move['from'] as String).toUpperCase()}  →  ${(move['to'] as String).toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(move['mine'] == true ? 'You' : 'Partner',
                  style: const TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(width: 9),
              const Text('3 ♥',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.bold)),
            ]),
          ),
      ]));

  Widget _finished(WordBridgeState s) {
    final finished = s.status == 'finished';
    final percentage = s.count == 0 ? 0 : (s.minMoves * 100 / s.count).round();
    return Column(children: [
      _panel(
          Column(children: [
            Icon(finished ? Icons.emoji_events_outlined : Icons.flag_outlined,
                size: 54, color: finished ? const Color(0xFF4B9464) : _muted),
            const SizedBox(height: 10),
            _heading(finished ? 'Bridge complete!' : 'Bridge ended'),
            const SizedBox(height: 10),
            Text('${s.start.toUpperCase()}  →  ${s.destination.toUpperCase()}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Text('${s.count} moves  ·  ${s.spent} hearts spent',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (finished) ...[
              const SizedBox(height: 8),
              Text('Minimum: ${s.minMoves} moves · ${s.minMoves * 3} hearts',
                  style: const TextStyle(color: _muted)),
              const SizedBox(height: 5),
              Text(
                  percentage == 100
                      ? 'Perfect Bridge! ❤️'
                      : '$percentage% heart efficiency',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 15),
              const Text('A shortest possible route:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(s.solution.map((e) => e.toUpperCase()).join(' → '),
                  textAlign: TextAlign.center),
            ] else if (s.spent > 0)
              const Text('Previously spent hearts are not refunded.'),
            const SizedBox(height: 16),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                    onPressed: () => setState(() => _newGameSetup = true),
                    icon: const Icon(Icons.replay),
                    label: const Text('Play another puzzle'))),
          ]),
          color: _mint),
      const SizedBox(height: 13),
      _history(s),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F7),
      appBar: AppBar(
          backgroundColor: const Color(0xFFFFF9F7),
          title: const Text('Word Bridge 💕'),
          actions: [
            IconButton(
                tooltip: 'Refresh',
                onPressed: _busy ? null : () => _refresh(),
                icon: const Icon(Icons.refresh))
          ]),
      body: SafeArea(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
            const Text('One letter closer, together.',
                style: TextStyle(fontSize: 16, color: _muted)),
            const SizedBox(height: 12),
            if (widget.store.demo)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _panel(
                      const Text(
                          'Demo: partner actions are simulated on this device.\n'
                          'Real couple matches are saved securely in Supabase.'),
                      color: _lilac)),
            if (_error != null) ...[
              _panel(
                  Row(children: [
                    const Icon(Icons.error_outline, color: Color(0xFFAA3357)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(_error!,
                            style: const TextStyle(color: Color(0xFFAA3357)))),
                  ]),
                  color: _pink),
              const SizedBox(height: 12),
            ],
            if (!widget.store.demo && !widget.store.paired)
              _panel(
                  const Text('Pair your Little Us accounts to play together.'))
            else if (state == null || _newGameSetup)
              _setup()
            else if (state.status == 'proposed')
              _lobby(state)
            else if (state.status == 'active')
              _playing(state)
            else
              _finished(state),
            if (_busy)
              const Padding(
                  padding: EdgeInsets.all(14),
                  child: Center(child: CircularProgressIndicator())),
          ])),
    );
  }
}
