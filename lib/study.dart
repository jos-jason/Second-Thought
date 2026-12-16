import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ChangeNotifier, debugPrint, immutable;
import 'package:shared_preferences/shared_preferences.dart';

import 'cards.dart';

/// The two ways a card is asked. Each is learned, and rated, separately.
enum Side {
  name('Name'),
  spot('Spot it');

  const Side(this.label);
  final String label;
}

enum Mode {
  names('Names', [Side.name]),
  spot('Spot it', [Side.spot]),
  mixed('Both', Side.values);

  const Mode(this.label, this.sides);
  final String label;
  final List<Side> sides;
}

@immutable
class StudyItem {
  const StudyItem(this.card, this.side);
  final Flashcard card;
  final Side side;
  String get key => '${card.name}|${side.name}';

  @override
  bool operator ==(Object other) => other is StudyItem && other.key == key;
  @override
  int get hashCode => key.hashCode;
}

/// Every card in [category] (all of them when null), asked the ways [mode] allows.
List<StudyItem> itemsFor(List<Flashcard> cards, Category? category, Mode mode) => [
  for (final card in cards)
    if (category == null || card.category == category)
      for (final side in mode.sides) StudyItem(card, side),
];

class Progress {
  const Progress({required this.rating, required this.step, required this.at, required this.reviews});

  /// 1 (no idea) to 5 (nailed it).
  final int rating;

  /// The review counter and time when it was last rated.
  final int step;
  final DateTime at;
  final int reviews;
}

/// How soon a card returns, by rating: after this many other cards, or after this much time away,
/// whichever comes first.
const cardGap = {1: 8, 2: 14, 3: 24, 4: 45, 5: 100};

/// When a shaky card is due and there are new cards too, the chance of showing a new one first.
const freshShare = 0.4;
const timeGap = {
  1: Duration(hours: 4),
  2: Duration(days: 1),
  3: Duration(days: 3),
  4: Duration(days: 7),
  5: Duration(days: 21),
};

/// Ratings, saved on the phone, and the choice of which card comes next.
class StudyStore extends ChangeNotifier {
  StudyStore(this._prefs, {math.Random? random, DateTime Function()? clock})
    : _random = random ?? math.Random(),
      _now = clock ?? DateTime.now {
    _load();
  }

  static const _progressKey = 'progress', _categoryKey = 'category', _modeKey = 'mode';

  final SharedPreferences _prefs;
  final math.Random _random;
  final DateTime Function() _now;
  final _progress = <String, Progress>{};
  int _step = 0;

  Category? get category => Category.values.asNameMap()[_prefs.getString(_categoryKey)];
  Mode get mode => Mode.values.asNameMap()[_prefs.getString(_modeKey)] ?? Mode.mixed;

  void choose({required Category? category, required Mode mode}) {
    category == null ? _prefs.remove(_categoryKey) : _prefs.setString(_categoryKey, category.name);
    _prefs.setString(_modeKey, mode.name);
    notifyListeners();
  }

  Progress? progressOf(StudyItem item) => _progress[item.key];
  int ratingOf(StudyItem item) => _progress[item.key]?.rating ?? 0;

  void rate(StudyItem item, int rating) {
    assert(rating >= 1 && rating <= 5);
    _step++;
    _progress[item.key] = Progress(
      rating: rating,
      step: _step,
      at: _now(),
      reviews: (_progress[item.key]?.reviews ?? 0) + 1,
    );
    _save();
    notifyListeners();
  }

  void reset() {
    _progress.clear();
    _step = 0;
    _prefs.remove(_progressKey);
    notifyListeners();
  }

  /// 1 or more once a card is due again.
  double _dueness(Progress p) {
    final byCards = (_step - p.step) / cardGap[p.rating]!;
    final byTime = _now().difference(p.at).inSeconds / timeGap[p.rating]!.inSeconds;
    return math.max(byCards, byTime);
  }

  /// The next card to show from [pool]. [recent] holds the names just shown, newest last: they sit
  /// out, both sides, so a card never follows itself and one side never gives away the other.
  StudyItem pick(List<StudyItem> pool, {List<String> recent = const []}) {
    assert(pool.isNotEmpty);
    var choices = pool;
    for (var hold = math.min(2, recent.length); hold > 0; hold--) {
      final held = recent.sublist(recent.length - hold).toSet();
      final rest = [
        for (final i in pool)
          if (!held.contains(i.card.name)) i,
      ];
      if (rest.isNotEmpty) {
        choices = rest;
        break;
      }
    }

    final fresh = <StudyItem>[];
    final seen = <(StudyItem, double due, double score)>[];
    for (final item in choices) {
      final p = _progress[item.key];
      if (p == null) {
        fresh.add(item);
      } else {
        final due = _dueness(p);
        seen.add((item, due, due * (6 - p.rating)));
      }
    }
    seen.sort((a, b) => b.$3.compareTo(a.$3));

    // Shaky cards that are due come first, then strong ones that are badly overdue, then new ones.
    // New cards still cut in ahead of due shaky ones some of the time, for breadth.
    final skipDue = fresh.isNotEmpty && _random.nextDouble() < freshShare;
    for (final (item, due, _) in seen) {
      if (!skipDue && due >= 1 && _progress[item.key]!.rating <= 3) return item;
    }
    for (final (item, due, _) in seen) {
      if (due >= 2) return item;
    }
    if (fresh.isNotEmpty) return fresh[_random.nextInt(fresh.length)];
    return seen.first.$1;
  }

  /// Cards rated 3 or lower, weakest first.
  List<StudyItem> weakSpots(List<StudyItem> pool) {
    final weak = [
      for (final i in pool)
        if (ratingOf(i) >= 1 && ratingOf(i) <= 3) i,
    ];
    weak.sort((a, b) {
      final byRating = ratingOf(a).compareTo(ratingOf(b));
      return byRating != 0 ? byRating : _progress[b.key]!.reviews.compareTo(_progress[a.key]!.reviews);
    });
    return weak;
  }

  void _load() {
    final raw = _prefs.getString(_progressKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _step = data['step'] as int;
      (data['cards'] as Map<String, dynamic>).forEach((key, value) {
        final v = (value as List).cast<int>();
        _progress[key] = Progress(
          rating: v[0],
          step: v[1],
          at: DateTime.fromMillisecondsSinceEpoch(v[2]),
          reviews: v[3],
        );
      });
    } catch (e) {
      debugPrint('Could not read saved progress: $e');
    }
  }

  void _save() {
    _prefs.setString(
      _progressKey,
      jsonEncode({
        'step': _step,
        'cards': {
          for (final e in _progress.entries)
            e.key: [e.value.rating, e.value.step, e.value.at.millisecondsSinceEpoch, e.value.reviews],
        },
      }),
    );
  }
}
