import 'package:flutter/material.dart';

import 'cards.dart';
import 'theme.dart';

/// A centred column that doesn't stretch across a tablet or a desktop window.
class Page extends StatelessWidget {
  const Page({super.key, required this.child, this.title, this.actions});
  final Widget child;
  final String? title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: BColors.cream,
      surfaceTintColor: Colors.transparent,
      foregroundColor: BColors.teal,
      title: title == null ? null : Text(title!, style: nunito(18, weight: FontWeight.w700)),
      centerTitle: true,
      actions: actions,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
      ),
    ),
  );
}

/// The Go! button: the Browser's gradient pill.
class GoButton extends StatelessWidget {
  const GoButton(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(gradient: goGradient, borderRadius: BorderRadius.circular(27)),
          child: Text(
            label,
            style: nunito(20, weight: FontWeight.w800, color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

/// A row of choices where one is picked.
class Choices<T> extends StatelessWidget {
  const Choices({super.key, required this.options, required this.selected, required this.onSelected});
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: BColors.field, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        for (final option in options.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: option.key == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(option.key),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: option.key == selected ? BColors.teal : null,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    option.value,
                    style: nunito(
                      15,
                      weight: FontWeight.w700,
                      color: option.key == selected ? Colors.white : BColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Everything on the back of a card. [scenario] adds its "spot it" text, for browsing.
class CardDetails extends StatelessWidget {
  const CardDetails(this.card, {super.key, this.scenario = false});
  final Flashcard card;
  final bool scenario;

  Widget _part(String title, String text) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title),
        Text(text, style: nunito(16, color: BColors.dark)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        card.name,
        textAlign: TextAlign.center,
        style: velvet(26, color: BColors.teal),
      ),
      const SizedBox(height: 12),
      Text(
        card.means,
        textAlign: TextAlign.center,
        style: nunito(19, weight: FontWeight.w700),
      ),
      _part('Example', card.example),
      _part('Catch it', card.catchIt),
      _part('Not to be confused with', card.notToBeConfusedWith),
      if (card.evidence != null) _part('Evidence', card.evidence!),
      if (card.source != null) ...[
        const SizedBox(height: 8),
        Text(card.source!, style: nunito(14, color: BColors.ink)),
      ],
      if (card.sourceUrl != null) SelectableText(card.sourceUrl!, style: nunito(12, color: BColors.teal)),
      if (scenario) _part('Spot it', card.spotIt),
    ],
  );
}
