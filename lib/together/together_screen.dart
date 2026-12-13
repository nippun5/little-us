import 'dart:async';
import 'package:flutter/material.dart';
import '../store.dart';
import 'together_catalog.dart';
import 'together_repository.dart';

const _ink = Color(0xFF443747);
const _muted = Color(0xFF817580);
const _coral = Color(0xFFC75E68);
const _lilac = Color(0xFFEDE3F6);
const _mint = Color(0xFFE2EFE5);
const _cream = Color(0xFFFFFAF4);

class OurTogetherFundScreen extends StatefulWidget {
  const OurTogetherFundScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<OurTogetherFundScreen> createState() => _OurTogetherFundScreenState();
}

class _OurTogetherFundScreenState extends State<OurTogetherFundScreen> {
  late final TogetherRepository repo;
  TogetherSnapshot? snapshot;
  Timer? refreshTimer;
  bool working = false;
  int page = 0;
  int goalCost = 250;
  final goalController = TextEditingController();

  @override
  void initState() {
    super.initState();
    repo = TogetherRepository(widget.store);
    _load();
    refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!working && mounted) _load(quiet: true);
    });
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    goalController.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (working) return;
    try {
      final next = await repo.load();
      if (mounted) setState(() => snapshot = next);
    } catch (e) {
      if (mounted && !quiet) _message(_error(e));
    }
  }

  String _error(Object e) =>
      e is Exception ? e.toString().replaceFirst('Exception: ', '') : '$e';
  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _act(Future<void> Function() job, {String? success}) async {
    if (working) return;
    setState(() => working = true);
    try {
      await job();
      final result = await repo.load();
      if (mounted) setState(() => snapshot = result);
      if (success != null) _message(success);
    } catch (e) {
      _message(_error(e));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<bool> _confirm(String title, String details) async =>
      await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: Text(title),
                content: Text(details),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Not now')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Confirm')),
                ],
              )) ??
      false;

  Widget _card(Widget child, {Color color = Colors.white}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x15443747))),
        child: child,
      );
  Widget _section(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(top: 13, bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: _ink,
                  fontFamily: 'Lora',
                  fontSize: 25,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
          title: const Text('Our Together Fund'),
          backgroundColor: _cream,
          actions: [
            IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: working ? null : _load),
          ]),
      body: SafeArea(
          child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Align(
            alignment: Alignment.topCenter,
            child: RefreshIndicator(
              onRefresh: () => _load(),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                  children: [
                    _card(
                        Row(children: [
                          const Icon(Icons.favorite_rounded,
                              color: _coral, size: 31),
                          const SizedBox(width: 13),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                const Text('Our shared hearts',
                                    style: TextStyle(color: _muted)),
                                Text('${snap?.coins ?? widget.store.coins}',
                                    style: const TextStyle(
                                        fontSize: 30,
                                        color: _ink,
                                        fontWeight: FontWeight.w900)),
                              ])),
                          const Text('Little goals, big moments',
                              style: TextStyle(color: _muted, fontSize: 11)),
                        ]),
                        color: const Color(0xFFFFEAC5)),
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final pair in <(int, String)>[
                        (0, 'Projects'),
                        (1, 'Dream wishlist'),
                        (2, 'Surprise gifts'),
                        (3, 'History')
                      ])
                        ChoiceChip(
                            label: Text(pair.$2),
                            selected: page == pair.$1,
                            onSelected: (_) => setState(() => page = pair.$1)),
                    ]),
                    if (working) const LinearProgressIndicator(minHeight: 2),
                    if (snap == null)
                      const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(child: CircularProgressIndicator()))
                    else if (page == 0)
                      ..._projects(snap)
                    else if (page == 1)
                      ..._wishes(snap)
                    else if (page == 2)
                      ..._gifts(snap)
                    else
                      ..._history(snap),
                  ]),
            )),
      )),
    );
  }

  List<Widget> _projects(TogetherSnapshot snap) {
    final active = snap.active;
    return [
      _section('Choose something together',
          'Propose, agree, fund it together, then enjoy it.'),
      if (active != null) ...[
        _project(active),
        const SizedBox(height: 16),
      ] else
        _card(
            const Text(
                'No active project. Choose one below, or create a dream on the Wishlist tab.'),
            color: _mint),
      const SizedBox(height: 12),
      for (final item in togetherTemplates)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: _card(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(item.emoji, style: const TextStyle(fontSize: 27)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(item.description,
                        style: const TextStyle(color: _muted, fontSize: 12)),
                  ])),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Text('${item.hearts} hearts',
                  style: const TextStyle(
                      color: _coral, fontWeight: FontWeight.bold)),
              const Spacer(),
              OutlinedButton(
                  onPressed: working ||
                          active != null ||
                          (!widget.store.paired && !widget.store.demo)
                      ? null
                      : () => _act(() => repo.propose(item.id),
                          success: 'Proposal sent to your partner.'),
                  child: const Text('Propose')),
            ]),
          ])),
        ),
      _section('Memories from completed projects',
          'Fund and complete more goals to grow this list.'),
      ...snap.projects
          .where((p) => p['status'] == 'completed' && p['template'] != 'wish')
          .map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _pastProject(p))),
    ];
  }

  Widget _project(Map<String, dynamic> p) {
    final status = p['status'] as String;
    final price = (p['price'] as num).toInt();
    final funded = (p['funded'] as num).toInt();
    final remaining = price - funded;
    final mine = p['proposed_by_me'] == true;
    final date = togetherDateQuestions.containsKey(p['template']);
    return _card(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p['title'] as String,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 4),
          Text(
              status == 'proposed'
                  ? 'Waiting for both of you to agree'
                  : status == 'funding'
                      ? 'Working toward this together'
                      : 'Unlocked! Enjoy your shared experience.',
              style: const TextStyle(color: _muted, fontSize: 13)),
          const SizedBox(height: 12),
          LinearProgressIndicator(
              value: price == 0 ? 0 : funded / price,
              minHeight: 9,
              borderRadius: BorderRadius.circular(12),
              color: _coral,
              backgroundColor: _lilac),
          const SizedBox(height: 8),
          Text(
              '$funded / $price hearts · You gave ${p['me_contributed'] ?? 0} · Partner gave ${p['partner_contributed'] ?? 0}',
              style: const TextStyle(fontSize: 12, color: _muted)),
          const SizedBox(height: 14),
          if (status == 'proposed') ...[
            if (!mine) ...[
              const Text(
                  'Your partner proposed this. Do you want to work on it together?'),
              Wrap(spacing: 8, children: [
                FilledButton(
                    onPressed: working
                        ? null
                        : () => _act(() => repo.decide(p['id'], true),
                            success: 'Project approved!'),
                    child: const Text('Yes, together!')),
                TextButton(
                    onPressed: working
                        ? null
                        : () => _act(() => repo.decide(p['id'], false)),
                    child: const Text('Decline')),
              ]),
            ] else ...[
              const Text(
                  'Waiting for your person to approve. No hearts have been spent.'),
              if (widget.store.demo)
                FilledButton.tonal(
                    onPressed: working
                        ? null
                        : () => _act(
                            () => repo.simulatePartnerDecision(p['id'], true)),
                    child: const Text('Demo: partner approves')),
            ],
            TextButton(
                onPressed:
                    working ? null : () => _act(() => repo.cancel(p['id'])),
                child: const Text('Cancel proposal')),
          ],
          if (status == 'funding') ...[
            Text('$remaining hearts to go!',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 7),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final n in [10, 30, 50, 100, remaining])
                if (n > 0 &&
                    n <= remaining &&
                    [10, 30, 50, 100, remaining].indexOf(n) ==
                        [10, 30, 50, 100, remaining].lastIndexOf(n))
                  OutlinedButton(
                      onPressed: working || widget.store.coins < n
                          ? null
                          : () async {
                              if (await _confirm('Contribute $n hearts?',
                                  'This takes $n hearts from your shared balance. Contributions cannot be refunded.')) {
                                await _act(() => repo.contribute(p['id'], n));
                              }
                            },
                      child:
                          Text(n == remaining ? 'Finish · $n' : '$n hearts')),
            ]),
            if (funded == 0)
              TextButton(
                  onPressed:
                      working ? null : () => _act(() => repo.cancel(p['id'])),
                  child: const Text('Cancel unstarted project')),
          ],
          if (status == 'unlocked' && date) ...[
            FilledButton.icon(
                onPressed: working ? null : () => _openDate(p),
                icon: const Icon(Icons.favorite_border),
                label: const Text('Play our date kit')),
            if (widget.store.demo && p['partner_voted'] != true)
              TextButton(
                  onPressed: working
                      ? null
                      : () => _act(() => repo.simulatePartnerVote(p['id'])),
                  child: const Text('Demo: partner completes their choices')),
          ],
          if (status == 'unlocked' && !date) ...[
            Text(p['template'] == 'pet_day'
                ? 'Your pet celebration is unlocked! Enjoy a few little moments, then both confirm completion.'
                : 'A shared dream unlocked. When you have enjoyed or planned it, both of you can mark it complete.'),
            if (p['template'] == 'pet_day')
              const DateKitMiniActivity(template: 'pet_day'),
            FilledButton.tonal(
                onPressed: working || p['my_done'] == true
                    ? null
                    : () => _act(() => repo.finish(p['id'])),
                child: Text(p['my_done'] == true
                    ? 'You marked it done ✓'
                    : 'I have done my part')),
            if (p['my_done'] == true && p['partner_done'] != true)
              const Text('Waiting for your partner to confirm.',
                  style: TextStyle(color: _muted)),
            if (widget.store.demo && p['partner_done'] != true)
              TextButton(
                  onPressed: working
                      ? null
                      : () => _act(() => repo.simulatePartnerFinish(p['id'])),
                  child: const Text('Demo: partner confirms completion')),
          ],
        ]),
        color: const Color(0xFFFFF3E6));
  }

  Widget _pastProject(Map<String, dynamic> p) => _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.check_circle, color: _coral),
            const SizedBox(width: 8),
            Expanded(
                child: Text('${p['title']} · ${p['price']} hearts',
                    style: const TextStyle(fontWeight: FontWeight.bold)))
          ]),
          if (togetherDateQuestions.containsKey(p['template'])) ...[
            const SizedBox(height: 6),
            TextButton(
                onPressed: () => _openDate(p),
                child: const Text('See our choices & play again')),
          ],
        ],
      ));

  void _openDate(Map<String, dynamic> p) {
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => TogetherDateKitScreen(
                  repo: repo,
                  project: p,
                  onChanged: () async {
                    await _load();
                  },
                ))).then((_) => _load());
  }

  List<Widget> _wishes(TogetherSnapshot snap) {
    final wishes = snap.projects
        .where((p) =>
            p['template'] == 'wish' ||
            togetherTemplate('${p['template']}')?.dream == true)
        .toList();
    return [
      _section('Our Dream Wishlist',
          'Dream big, choose together, and save your shared hearts.'),
      _card(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('A new dream',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
                controller: goalController,
                maxLength: 60,
                decoration: const InputDecoration(
                    labelText: 'What shall we dream about?',
                    hintText: 'See the northern lights together')),
            const Text('Heart target', style: TextStyle(color: _muted)),
            Wrap(spacing: 8, children: [
              for (final v in [150, 250, 400])
                ChoiceChip(
                    label: Text('$v'),
                    selected: goalCost == v,
                    onSelected: (_) => setState(() => goalCost = v)),
            ]),
            const SizedBox(height: 8),
            FilledButton(
                onPressed: working ||
                        snap.active != null ||
                        (!widget.store.paired && !widget.store.demo)
                    ? null
                    : () {
                        final title = goalController.text.trim();
                        if (title.length < 3) {
                          _message('Write a dream of at least 3 characters.');
                          return;
                        }
                        _act(
                                () => repo.propose('wish',
                                    title: title, target: goalCost),
                                success: 'Dream proposed!')
                            .then((_) {
                          if (mounted) goalController.clear();
                        });
                      },
                child: const Text('Propose our dream')),
            const SizedBox(height: 5),
            const Text(
                'You can fund one active goal at a time. Both partners approve before spending.',
                style: TextStyle(fontSize: 12, color: _muted)),
          ]),
          color: _lilac),
      if (snap.active != null &&
          (snap.active!['template'] == 'wish' ||
              togetherTemplate('${snap.active!['template']}')?.dream ==
                  true)) ...[
        _section('Our current dream', 'A little closer every day.'),
        _project(snap.active!),
      ],
      _section('Our dreams, past and present',
          'Every goal stays in your shared history.'),
      if (wishes.isEmpty)
        const Text('No wishlist dreams yet.', style: TextStyle(color: _muted)),
      for (final p in wishes)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _card(Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: _coral),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('${p['title']}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                        '${p['status']} · ${p['funded']} / ${p['price']} hearts',
                        style: const TextStyle(color: _muted, fontSize: 12)),
                  ])),
            ]))),
    ];
  }

  List<Widget> _gifts(TogetherSnapshot snap) => [
        _section('Little Surprise Gifts',
            'Small repeatable gestures, no approval needed.'),
        _card(
            const Text(
                'Surprises use your shared heart balance, so their cost appears in spending history. Gift contents stay hidden until opened.'),
            color: _lilac),
        const SizedBox(height: 12),
        for (final gift in togetherGifts)
          Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _card(Row(children: [
                Text(gift.emoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(gift.title,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${gift.price} hearts',
                          style: const TextStyle(color: _muted, fontSize: 12)),
                    ])),
                OutlinedButton(
                    onPressed: working ||
                            snap.coins < gift.price ||
                            (!widget.store.paired && !widget.store.demo)
                        ? null
                        : () async {
                            if (await _confirm('Send ${gift.title}?',
                                'This costs ${gift.price} shared hearts and cannot be undone.')) {
                              await _act(() => repo.sendGift(gift.id),
                                  success: 'Surprise sent!');
                            }
                          },
                    child: const Text('Send')),
              ]))),
        const SizedBox(height: 12),
        _section('Our surprises', 'Open the ones your partner has sent you.'),
        if (widget.store.demo)
          TextButton.icon(
              onPressed: working ? null : () => _act(repo.demoReceiveGift),
              icon: const Icon(Icons.science_outlined),
              label: const Text('Demo: receive a surprise from partner')),
        if (snap.gifts.isEmpty)
          const Text('No surprises yet.', style: TextStyle(color: _muted)),
        for (final g in snap.gifts)
          Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _card(Row(children: [
                Text(g['opened'] == true || g['mine'] == true ? '💌' : '🎁',
                    style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        g['mine'] == true
                            ? 'Surprise you sent'
                            : g['opened'] == true
                                ? (togetherGift('${g['kind']}')?.title ??
                                    'Sweet surprise')
                                : 'A surprise from your person!',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                if (g['mine'] != true && g['opened'] != true)
                  OutlinedButton(
                      onPressed: working
                          ? null
                          : () async {
                              await _act(() => repo.openGift('${g['id']}'));
                              final opened = snapshot?.gifts
                                  .where((item) => item['id'] == g['id'])
                                  .firstOrNull;
                              final gift = togetherGift('${opened?['kind']}');
                              if (mounted && gift != null) {
                                await showDialog<void>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                          title: Text(
                                              '${gift.emoji} ${gift.title}'),
                                          content: Text(gift.message),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('Aww 💕'))
                                          ],
                                        ));
                              }
                            },
                      child: const Text('Open')),
              ]))),
      ];

  List<Widget> _history(TogetherSnapshot snap) => [
        _section('Where our hearts went',
            'A private, shared record of every project contribution and gift.'),
        _card(
            const Text(
                'Contributions and gifts spend the same shared balance as your existing room purchases. This screen records Together Fund spending only.'),
            color: _mint),
        const SizedBox(height: 12),
        if (snap.ledger.isEmpty)
          const Text('No heart spending here yet.',
              style: TextStyle(color: _muted)),
        for (final l in snap.ledger)
          Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _card(Row(children: [
                Icon(l['kind'] == 'gift' ? Icons.card_giftcard : Icons.favorite,
                    color: _coral),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('${l['label']}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                          l['mine'] == true
                              ? 'You contributed'
                              : 'Your partner contributed',
                          style: const TextStyle(color: _muted, fontSize: 12)),
                    ])),
                Text('-${l['amount']} ♥',
                    style: const TextStyle(
                        color: _coral, fontWeight: FontWeight.bold)),
              ]))),
      ];
}

/// Three real, choice-driven mini date kits. Selections sync through Supabase;
/// the optional replayable moments at the bottom are purely local, free play.
class TogetherDateKitScreen extends StatefulWidget {
  const TogetherDateKitScreen(
      {super.key,
      required this.repo,
      required this.project,
      required this.onChanged});
  final TogetherRepository repo;
  final Map<String, dynamic> project;
  final Future<void> Function() onChanged;
  @override
  State<TogetherDateKitScreen> createState() => _TogetherDateKitScreenState();
}

class _TogetherDateKitScreenState extends State<TogetherDateKitScreen> {
  final Map<String, String> answers = {};
  bool saving = false;
  Timer? poll;
  late Map<String, dynamic> project;
  @override
  void initState() {
    super.initState();
    project = widget.project;
    poll = Timer.periodic(const Duration(seconds: 12), (_) => _refresh());
  }

  @override
  void dispose() {
    poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted || saving) return;
    try {
      final snapshot = await widget.repo.load();
      final next =
          snapshot.projects.firstWhere((p) => p['id'] == project['id']);
      if (mounted) setState(() => project = next);
    } catch (_) {/* Retry at the next refresh. */}
  }

  Future<void> _submit() async {
    if (!validTogetherDateChoices('${project['template']}', answers)) return;
    setState(() => saving = true);
    try {
      await widget.repo.vote('${project['id']}', answers);
      await widget.onChanged();
      final snapshot = await widget.repo.load();
      final refreshed =
          snapshot.projects.firstWhere((p) => p['id'] == project['id']);
      if (mounted) setState(() => project = refreshed);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = togetherDateQuestions['${project['template']}'] ??
        const <TogetherChoice>[];
    final mine = project['my_vote'] == null
        ? null
        : Map<String, dynamic>.from(project['my_vote'] as Map);
    final other = project['partner_vote'] == null
        ? null
        : Map<String, dynamic>.from(project['partner_vote'] as Map);
    final done = project['status'] == 'completed';
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
          title: Text('${project['title']}'),
          backgroundColor: _cream,
          actions: [
            IconButton(
                tooltip: 'Refresh choices',
                icon: const Icon(Icons.refresh),
                onPressed: _refresh)
          ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(
            done
                ? 'Look what we chose together!'
                : 'Build our little date together',
            style: const TextStyle(
                fontFamily: 'Lora',
                fontSize: 26,
                color: _ink,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        Text(
            done
                ? 'Matching ideas feel magical; different ones give you something new to talk about.'
                : 'Make three choices privately. They are revealed once both partners submit.',
            style: const TextStyle(color: _muted)),
        const SizedBox(height: 18),
        for (final q in questions)
          Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.question,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 17)),
                    const SizedBox(height: 8),
                    if (mine != null) ...[
                      Text('You: ${mine[q.key]}',
                          style: const TextStyle(
                              color: _coral, fontWeight: FontWeight.bold)),
                      Text(
                          other == null
                              ? 'Partner: waiting for their choices…'
                              : 'Partner: ${other[q.key]}',
                          style: const TextStyle(color: _muted)),
                      if (other != null && mine[q.key] == other[q.key])
                        const Text('A matching thought! ❤️',
                            style: TextStyle(color: _coral)),
                    ] else
                      Wrap(spacing: 7, children: [
                        for (final option in q.options)
                          ChoiceChip(
                              label: Text(option),
                              selected: answers[q.key] == option,
                              onSelected: (_) =>
                                  setState(() => answers[q.key] = option)),
                      ]),
                  ]),
            ),
          ),
        if (mine == null)
          FilledButton.icon(
              onPressed: saving ||
                      !validTogetherDateChoices(
                          '${project['template']}', answers)
                  ? null
                  : _submit,
              icon: const Icon(Icons.favorite_outline),
              label: const Text('Save my three choices')),
        if (!done &&
            widget.repo.store.demo &&
            project['partner_voted'] != true) ...[
          TextButton(
              onPressed: saving
                  ? null
                  : () async {
                      try {
                        await widget.repo
                            .simulatePartnerVote('${project['id']}');
                        final snapshot = await widget.repo.load();
                        final refreshed = snapshot.projects
                            .firstWhere((p) => p['id'] == project['id']);
                        if (mounted) setState(() => project = refreshed);
                        await widget.onChanged();
                      } catch (e) {
                        if (mounted)
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('$e')));
                      }
                    },
              child: const Text('Demo: partner completes choices')),
        ],
        if (done) ...[
          const SizedBox(height: 16),
          const Text('A little activity for our date',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          DateKitMiniActivity(template: '${project['template']}'),
          const SizedBox(height: 8),
          const Text(
              'These bonus interactions are free and local. Your shared plan stays saved.',
              style: TextStyle(color: _muted, fontSize: 12)),
        ],
      ]),
    );
  }
}

class DateKitMiniActivity extends StatefulWidget {
  const DateKitMiniActivity({super.key, required this.template});
  final String template;
  @override
  State<DateKitMiniActivity> createState() => _DateKitMiniActivityState();
}

class _DateKitMiniActivityState extends State<DateKitMiniActivity> {
  final Set<int> completed = {};
  int mood = 0;
  @override
  Widget build(BuildContext context) {
    final movie = widget.template == 'movie_kit';
    final cooking = widget.template == 'cooking_kit';
    final pet = widget.template == 'pet_day';
    final steps = pet
        ? [
            'Choose a favorite toy',
            'Play fetch',
            'Give a cuddle',
            'Take a cute picture',
            'Pick a silly nickname',
            'Make a little wish'
          ]
        : movie
            ? [
                'Predict an ending',
                'Share a snack',
                'Quote a funny line',
                'Spot a plot twist',
                'Pick a favorite scene',
                'Give it a heart'
              ]
            : cooking
                ? [
                    'Choose your ingredients',
                    'Prepare the dish',
                    'Plate it together',
                    'Taste-test',
                    'Describe the flavor',
                    'Give your chef a compliment'
                  ]
                : [
                    'Choose a destination',
                    'Plan the route',
                    'Pick a surprise stop',
                    'Take a picture',
                    'Share a sweet thought',
                    'Choose our next date'
                  ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration:
          BoxDecoration(color: _lilac, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            pet
                ? '🐾 A Special Pet Day'
                : movie
                    ? '🍿 Movie Night Bingo'
                    : cooking
                        ? '👩‍🍳 Our Cooking Challenge'
                        : '☀️ A Little Date Quest',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text(
            'Tap the moments as you do them. There are no hearts or rewards here.',
            style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 10),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (var i = 0; i < steps.length; i++)
            FilterChip(
              label: Text(steps[i]),
              selected: completed.contains(i),
              onSelected: (on) =>
                  setState(() => on ? completed.add(i) : completed.remove(i)),
            ),
        ]),
        const SizedBox(height: 8),
        Text(
            completed.length == steps.length
                ? 'We did it together! 💕'
                : '${completed.length}/${steps.length} little moments',
            style: const TextStyle(color: _ink, fontWeight: FontWeight.bold)),
        Row(children: [
          const Text('Our mood: ', style: TextStyle(color: _muted)),
          for (var i = 0; i < 3; i++)
            IconButton(
                tooltip: ['Sweet', 'Silly', 'Adventurous'][i],
                onPressed: () => setState(() => mood = i),
                icon: Icon(
                    [
                      Icons.favorite,
                      Icons.sentiment_very_satisfied,
                      Icons.explore
                    ][i],
                    color: mood == i ? _coral : _muted)),
          const Spacer(),
          TextButton(
              onPressed: () => setState(() {
                    completed.clear();
                    mood = 0;
                  }),
              child: const Text('Replay')),
        ]),
      ]),
    );
  }
}
