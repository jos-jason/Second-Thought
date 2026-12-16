import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_thought/cards.dart';
import 'package:second_thought/main.dart';
import 'package:second_thought/study.dart';
import 'package:second_thought/widgets.dart' show CardDetails;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final cards = parseCards(File('cards.md').readAsStringSync());
  var now = DateTime(2026, 1, 1);

  Future<StudyStore> newStore() async {
    SharedPreferences.setMockInitialValues({});
    return StudyStore(await SharedPreferences.getInstance(), random: Random(1), clock: () => now);
  }

  test('the deck parses completely', () {
    expect(cards.length, 60);
    expect(cards.map((c) => c.name).toSet().length, 60);
    for (final category in Category.values) {
      expect(cards.where((c) => c.category == category).length, 30);
    }
    for (final c in cards) {
      final parts = [c.group, c.means, c.example, c.catchIt, c.notToBeConfusedWith, c.spotIt];
      expect(parts.every((p) => p.isNotEmpty), isTrue, reason: c.name);
      expect(c.evidence != null, c.category == Category.bias, reason: c.name);
      expect(c.source != null, c.category == Category.bias, reason: c.name);
      expect(c.source?.contains('<') ?? false, isFalse, reason: c.name);
    }
    final anchoring = cards.firstWhere((c) => c.name == 'Anchoring');
    expect(anchoring.source, 'Klein and others 2014, Many Labs replication');
    expect(anchoring.sourceUrl, 'https://www.doi.org/10.1027/1864-9335/A000178');
    // One plain quotation loses its marks; a dialogue keeps them.
    expect(cards.firstWhere((c) => c.name == 'Straw man').spotIt, startsWith('Ana'));
    expect(cards.firstWhere((c) => c.name == 'Motte-and-bailey').spotIt, startsWith('"All news'));
  });

  test('a weak card comes back soon and a strong one does not', () async {
    final store = await newStore();
    final pool = itemsFor(cards, null, Mode.names);
    final recent = <String>[];
    final shown = <StudyItem>[];
    for (var i = 0; i < 40; i++) {
      final item = store.pick(pool, recent: recent);
      recent.add(item.card.name);
      shown.add(item);
      store.rate(item, i == 0 ? 1 : 5);
      if (i > 0 && item == shown.first) break;
    }
    expect(shown.last, shown.first);
    expect(shown.length - 1, inInclusiveRange(8, 25));
  });

  test('new cards keep turning up while weak ones are waiting', () async {
    final store = await newStore();
    final pool = itemsFor(cards, null, Mode.names);
    final recent = <String>[];
    final weak = <StudyItem>[];
    var fresh = 0, repeats = 0;
    for (var i = 0; i < 60; i++) {
      final item = store.pick(pool, recent: recent);
      recent.add(item.card.name);
      if (weak.contains(item)) {
        repeats++;
      } else {
        fresh++;
      }
      if (i < 10) weak.add(item);
      store.rate(item, 1);
    }
    expect(fresh, greaterThan(20));
    expect(repeats, greaterThan(5));
  });

  test('neither side of a card follows the other', () async {
    final store = await newStore();
    final pool = itemsFor(cards.take(5).toList(), null, Mode.mixed);
    final recent = <String>[];
    for (var i = 0; i < 100; i++) {
      final item = store.pick(pool, recent: recent);
      if (recent.isNotEmpty) expect(item.card.name, isNot(recent.last));
      recent.add(item.card.name);
      store.rate(item, 1 + i % 5);
    }
  });

  test('cards left alone come due again', () async {
    final store = await newStore();
    final pool = itemsFor(cards.take(3).toList(), null, Mode.names);
    store.rate(pool[0], 4);
    expect(store.pick(pool), isNot(pool[0]));
    now = now.add(const Duration(days: 30));
    expect(store.pick(pool), pool[0]);
  });

  test('works with a pool of one, and progress survives a restart', () async {
    final store = await newStore();
    final pool = itemsFor(cards.take(1).toList(), null, Mode.names);
    store.rate(store.pick(pool, recent: [pool.single.card.name]), 2);
    expect(store.pick(pool, recent: [pool.single.card.name]), pool.single);

    final again = StudyStore(await SharedPreferences.getInstance());
    expect(again.ratingOf(pool.single), 2);
    expect(again.weakSpots(pool), pool);
    again.reset();
    expect(again.ratingOf(pool.single), 0);
  });

  testWidgets('study a card, rate it, see it in weak spots, on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await newStore();
    await tester.pumpWidget(SecondThoughtApp(cards: cards, store: store));
    await tester.scrollUntilVisible(find.text('Study'), 100);
    await tester.tap(find.text('Study'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 20'), findsOneWidget);
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barely'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 20'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Weak spots'), 100);
    await tester.tap(find.text('Weak spots'));
    await tester.pumpAndSettle();
    expect(find.text('Drill these'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bias card shows where to check its label', (tester) async {
    final card = cards.firstWhere((c) => c.name == 'Anchoring');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: CardDetails(card))),
      ),
    );
    expect(find.text(card.source!), findsOneWidget);
    expect(find.text(card.sourceUrl!), findsOneWidget);
  });
}
