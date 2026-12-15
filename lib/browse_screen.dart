import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cards.dart';
import 'study.dart';
import 'study_screen.dart';
import 'theme.dart';
import 'widgets.dart' as ui;

/// Every card, grouped as in cards.md, with a search box.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.cards});
  final List<Flashcard> cards;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final found = [
      for (final c in widget.cards)
        if (q.isEmpty || c.name.toLowerCase().contains(q) || c.means.toLowerCase().contains(q)) c,
    ];
    final rows = <Widget>[];
    String? group;
    for (final card in found) {
      if (card.group != group) {
        group = card.group;
        rows.add(Padding(padding: const EdgeInsets.only(top: 18), child: SectionHeader(group)));
      }
      rows.add(
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(card.name, style: nunito(17, weight: FontWeight.w700)),
          subtitle: Text(card.means, style: nunito(14, color: BColors.ink)),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _CardScreen(card))),
        ),
      );
    }
    return ui.Page(
      title: 'Browse',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: CustomPaint(
              painter: const SolidDotBorderPainter(),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                style: nunito(17),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(14),
                  hintText: 'Search',
                  hintStyle: nunito(17, color: BColors.faint),
                ),
              ),
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text('No cards match', style: nunito(16, color: BColors.faint)),
                  )
                : ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: rows),
          ),
        ],
      ),
    );
  }
}

class _CardScreen extends StatelessWidget {
  const _CardScreen(this.card);
  final Flashcard card;

  @override
  Widget build(BuildContext context) => ui.Page(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
      child: ui.CardDetails(card, scenario: true),
    ),
  );
}

/// The cards rated 3 or lower in the chosen deck, and a way to drill just those.
class WeakSpotsScreen extends StatelessWidget {
  const WeakSpotsScreen({super.key, required this.store, required this.pool});
  final StudyStore store;
  final List<StudyItem> pool;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final weak = store.weakSpots(pool);
      return ui.Page(
        title: 'Weak spots',
        child: weak.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Nothing here yet. Cards you rate 3 or lower show up on this list.',
                    textAlign: TextAlign.center,
                    style: nunito(16, color: BColors.ink),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      children: [
                        for (final item in weak)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                            title: Text(item.card.name, style: nunito(17, weight: FontWeight.w700)),
                            subtitle: Text(item.side.label, style: nunito(14, color: BColors.ink)),
                            trailing: Text(
                              '${store.ratingOf(item)}',
                              style: nunito(20, weight: FontWeight.w800, color: BColors.orange),
                            ),
                            onTap: () =>
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => _CardScreen(item.card))),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: ui.GoButton(
                      'Drill these',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              StudyScreen(store: store, pool: weak, length: math.min(sessionLength, weak.length)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}
