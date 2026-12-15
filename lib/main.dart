import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cards.dart';
import 'home_screen.dart';
import 'study.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cards = parseCards(await rootBundle.loadString('cards.md'));
  final store = StudyStore(await SharedPreferences.getInstance());
  runApp(SecondThoughtApp(cards: cards, store: store));
}

class SecondThoughtApp extends StatelessWidget {
  const SecondThoughtApp({super.key, required this.cards, required this.store});
  final List<Flashcard> cards;
  final StudyStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Second Thought',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: HomeScreen(cards: cards, store: store),
  );
}
