# Second Thought

Flashcards for spotting logical fallacies and biases, in the style of the Timer and Browser apps (cream `#F5F0E8`,
teal `#59ABA3`, Nunito, dotted gapped borders, with Mission Time's Velvet Monoline for card names). Flutter, built
first for Android.

- 60 cards, each asked two ways: by name, and as a scenario ("Spot it")
- Flip, then rate yourself 1 to 5; weak cards come back sooner
- Weak spots, browse and search; works offline, progress stays on the device

## The deck

Everything is in [`cards.md`](cards.md), which the app reads as it is. Edit it and rebuild. Progress is stored by card
name, so renaming a card starts it over as new.

## How cards are chosen

A rated card is due again after this many other ratings, or this much time, whichever comes first:

| Rating | Cards | Time |
|---|---|---|
| 1 | 3 | 4 hours |
| 2 | 6 | 1 day |
| 3 | 12 | 3 days |
| 4 | 30 | 7 days |
| 5 | 80 | 21 days |

Due cards rated 1 to 3 come first, then stronger ones that are twice overdue, then new ones.

## Build

```bash
flutter build apk --release --target-platform android-arm64   # build/app/outputs/flutter-apk/app-release.apk
```

Release builds are signed with the debug key for now. `flutter test` fails to load from a path containing an
apostrophe, so run it from a copy elsewhere.

Card list based on School of Thought's [fallacy](https://yourlogicalfallacyis.com) and
[bias](https://www.yourbias.is) decks, CC BY-NC.
