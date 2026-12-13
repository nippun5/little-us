import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:little_us/store.dart';
import 'package:little_us/fridge_widget.dart';
import 'package:little_us/together/together_repository.dart';

class MemoryFridge implements FridgeBridge {
  @override bool get supported => false;
  @override Future<void> update(Map<String, Object?> snapshot) async {}
  @override Future<bool> requestPin() async => false;
}

void main() {
  late AppStore store;
  late TogetherRepository repo;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = AppStore(await SharedPreferences.getInstance(),
        fridgeBridge: MemoryFridge());
    await store.startDemo();
    repo = TogetherRepository(store);
  });
  tearDown(() => store.dispose());

  test('proposal needs partner approval before hearts can be spent', () async {
    await repo.propose('weekend_kit');
    final p = (await repo.load()).active!;
    expect(p['status'], 'proposed');
    await expectLater(repo.contribute(p['id'] as String, 10), throwsStateError);
    await repo.simulatePartnerDecision(p['id'] as String, true);
    expect((await repo.load()).active!['status'], 'funding');
  });

  test('same common balance is used and cannot overspend', () async {
    await repo.propose('movie_kit');
    final id = (await repo.load()).active!['id'] as String;
    await repo.simulatePartnerDecision(id, true);
    final oldBalance = store.coins;
    await repo.contribute(id, 30);
    expect(store.coins, oldBalance - 30);
    await expectLater(repo.contribute(id, 200), throwsStateError);
    expect(store.coins, oldBalance - 30);
    expect((await repo.load()).active!['funded'], 30);
  });

  test('cancel only allowed before any heart contribution', () async {
    await repo.propose('weekend_kit');
    final id = (await repo.load()).active!['id'] as String;
    await repo.simulatePartnerDecision(id, true);
    await repo.contribute(id, 10);
    await expectLater(repo.cancel(id), throwsStateError);
  });

  test('small gift charges hearts once and records it', () async {
    final old = store.coins;
    await repo.sendGift('hug');
    expect(store.coins, old - 15);
    expect((await repo.load()).ledger.first['kind'], 'gift');
    await repo.demoReceiveGift();
    final incoming = (await repo.load()).gifts.first;
    expect(incoming['kind'], null);
    await repo.openGift(incoming['id'] as String);
    expect((await repo.load()).gifts.first['kind'], 'hug');
  });

  test('demo data is removed when demo home is erased', () async {
    await repo.propose('movie_kit');
    expect(store.prefs.getString(TogetherRepository.demoKey), isNotNull);
    await store.leave();
    expect(store.prefs.getString(TogetherRepository.demoKey), isNull);
  });
}
