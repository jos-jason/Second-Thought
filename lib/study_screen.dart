import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'study.dart';
import 'theme.dart';
import 'widgets.dart' as ui;

const sessionLength = 20;
const _ratingLabels = ['No idea', 'Barely', 'Sort of', 'Good', 'Nailed it'];
const _ratingColors = [BColors.orange, Color(0xFFC9A04A), Color(0xFF8FB89A), BColors.trail, BColors.teal];

/// A run of cards: read the front, flip, rate yourself, repeat.
class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key, required this.store, required this.pool, this.length = sessionLength});
  final StudyStore store;
  final List<StudyItem> pool;
  final int length;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> with SingleTickerProviderStateMixin {
  late final _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  final _recent = <String>[];
  final _ratings = <int>[];
  late StudyItem _item;
  bool _revealed = false;

  bool get _done => _ratings.length >= widget.length;

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _next() {
    _item = widget.store.pick(widget.pool, recent: _recent);
    _recent.add(_item.card.name);
    _revealed = false;
    _flip.value = 0;
  }

  void _turn() {
    if (_done) return;
    if (_flip.value < 0.5) {
      _flip.forward();
      setState(() => _revealed = true);
    } else {
      _flip.reverse();
    }
  }

  void _rate(int rating) {
    if (!_revealed || _done) return;
    HapticFeedback.selectionClick();
    widget.store.rate(_item, rating);
    setState(() {
      _ratings.add(rating);
      if (!_done) _next();
    });
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.space): _turn,
      for (var i = 1; i <= 5; i++) SingleActivator(LogicalKeyboardKey(0x30 + i)): () => _rate(i),
    },
    child: Focus(
      autofocus: true,
      child: ui.Page(
        title: _done ? 'Done' : '${_ratings.length + 1} of ${widget.length}',
        child: Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 16), child: _done ? _summary(context) : _card()),
      ),
    ),
  );

  Widget _card() => Column(
    children: [
      Expanded(
        child: Semantics(
          button: true,
          hint: 'Flips the card',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _turn,
            child: AnimatedBuilder(
              animation: _flip,
              builder: (context, _) {
                final back = _flip.value >= 0.5;
                // Past halfway the back is shown, turned the other way so its text isn't mirrored.
                final angle = (back ? _flip.value - 1 : _flip.value) * math.pi;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: SizedBox.expand(
                    child: CustomPaint(
                      painter: const GappedBorderPainter(radius: 22),
                      child: back ? _back() : _front(),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 92,
        child: _revealed
            ? _ratingRow()
            : Align(
                alignment: Alignment.bottomCenter,
                child: ui.GoButton('Show answer', onTap: _turn),
              ),
      ),
    ],
  );

  Widget _front() {
    final spot = _item.side == Side.spot;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          SectionHeader(spot ? 'What’s going wrong here?' : _item.card.category.label),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  spot ? _item.card.spotIt : _item.card.name,
                  textAlign: TextAlign.center,
                  style: spot ? nunito(23, weight: FontWeight.w600) : velvet(36),
                ),
              ),
            ),
          ),
          Text('Tap to flip', style: nunito(13, color: BColors.faint)),
        ],
      ),
    );
  }

  Widget _back() => SingleChildScrollView(
    key: ValueKey(_item.key),
    padding: const EdgeInsets.all(28),
    child: ui.CardDetails(_item.card),
  );

  Widget _ratingRow() => Column(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      FittedBox(
        child: Text('How well did you know it?', style: nunito(14, color: BColors.ink)),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  button: true,
                  label: '${i + 1}, ${_ratingLabels[i]}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => _rate(i + 1),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(color: _ratingColors[i], borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${i + 1}',
                            style: nunito(20, weight: FontWeight.w800, color: Colors.white),
                          ),
                          FittedBox(
                            child: Text(
                              _ratingLabels[i],
                              style: nunito(11, weight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _summary(BuildContext context) {
    final knew = _ratings.where((r) => r >= 4).length;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$knew of ${_ratings.length}',
          textAlign: TextAlign.center,
          style: velvet(44, color: BColors.teal),
        ),
        const SizedBox(height: 8),
        Text(
          'rated Good or better',
          textAlign: TextAlign.center,
          style: nunito(16, color: BColors.ink),
        ),
        const SizedBox(height: 40),
        ui.GoButton(
          'Keep going',
          onTap: () => setState(() {
            _ratings.clear();
            _next();
          }),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Finish',
            style: nunito(17, weight: FontWeight.w700, color: BColors.teal),
          ),
        ),
      ],
    );
  }
}
