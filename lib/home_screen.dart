import 'package:flutter/material.dart';

import 'browse_screen.dart';
import 'cards.dart';
import 'study.dart';
import 'study_screen.dart';
import 'theme.dart';
import 'widgets.dart' as ui;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.cards, required this.store});
  final List<Flashcard> cards;
  final StudyStore store;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> _confirmReset(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reset progress?', style: nunito(20, weight: FontWeight.w800)),
        content: Text('Every card goes back to new. This can’t be undone.', style: nunito(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: BColors.destructive)),
          ),
        ],
      ),
    );
    if (yes == true) store.reset();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final pool = itemsFor(cards, store.category, store.mode);
      final weak = store.weakSpots(pool);
      return ui.Page(
        actions: [
          PopupMenuButton<void>(
            color: BColors.cream,
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: () => _confirmReset(context),
                child: Text('Reset progress', style: nunito(16)),
              ),
            ],
          ),
        ],
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Text('Second Thought', textAlign: TextAlign.center, style: velvet(30)),
                  const SizedBox(height: 6),
                  Text(
                    'Critical thinking flashcards',
                    textAlign: TextAlign.center,
                    style: nunito(16, color: BColors.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const SectionHeader('Deck'),
            ui.Choices<Category?>(
              options: {null: 'All', for (final c in Category.values) c: c.label},
              selected: store.category,
              onSelected: (c) => store.choose(category: c, mode: store.mode),
            ),
            const SizedBox(height: 12),
            ui.Choices<Mode>(
              options: {for (final m in Mode.values) m: m.label},
              selected: store.mode,
              onSelected: (m) => store.choose(category: store.category, mode: m),
            ),
            const SizedBox(height: 28),
            _Mastery(pool: pool, store: store),
            const SizedBox(height: 28),
            CustomPaint(
              painter: const GappedBorderPainter(radius: 37),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: ui.GoButton(
                  'Study',
                  onTap: () => _open(context, StudyScreen(store: store, pool: pool)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Link(
              icon: Icons.adjust,
              label: 'Weak spots',
              detail: '${weak.length}',
              onTap: () => _open(context, WeakSpotsScreen(store: store, pool: pool)),
            ),
            _Link(
              icon: Icons.menu_book_outlined,
              label: 'Browse cards',
              detail: '${cards.length}',
              onTap: () => _open(context, BrowseScreen(cards: cards)),
            ),
            const SizedBox(height: 24),
            Text(
              'Card list based on School of Thought’s fallacy and bias decks (CC BY-NC).',
              textAlign: TextAlign.center,
              style: nunito(12, color: BColors.faint),
            ),
          ],
        ),
      );
    },
  );
}

/// How much of the chosen deck is strong, shaky, weak or still new.
class _Mastery extends StatelessWidget {
  const _Mastery({required this.pool, required this.store});
  final List<StudyItem> pool;
  final StudyStore store;

  @override
  Widget build(BuildContext context) {
    var strong = 0, shaky = 0, weak = 0;
    for (final item in pool) {
      final r = store.ratingOf(item);
      if (r >= 4) {
        strong++;
      } else if (r == 3) {
        shaky++;
      } else if (r > 0) {
        weak++;
      }
    }
    final parts = [
      ('Strong', strong, BColors.teal),
      ('Shaky', shaky, BColors.orange),
      ('Weak', weak, BColors.red),
      ('New', pool.length - strong - shaky - weak, BColors.track),
    ];
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (_, count, color) in parts)
                  if (count > 0)
                    Expanded(
                      flex: count,
                      child: ColoredBox(color: color),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            for (final (label, count, color) in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text('$label $count', style: nunito(13, color: BColors.ink)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.label, required this.detail, required this.onTap});
  final IconData icon;
  final String label, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
    leading: Icon(icon, color: BColors.teal),
    title: Text(label, style: nunito(17, weight: FontWeight.w700)),
    trailing: Text(detail, style: nunito(15, color: BColors.faint)),
    onTap: onTap,
  );
}
