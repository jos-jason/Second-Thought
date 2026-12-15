/// One entry in cards.md.
class Flashcard {
  Flashcard({required this.name, required this.category, required this.group, required Map<String, String> fields})
    : means = fields['Means'] ?? '',
      example = fields['Example'] ?? '',
      catchIt = fields['Catch it'] ?? '',
      notToBeConfusedWith = fields['Not to be confused with'] ?? '',
      evidence = fields['Evidence'],
      source = _citation(fields['Source']),
      sourceUrl = _link.firstMatch(fields['Source'] ?? '')?.group(1),
      spotIt = _unquote(fields['Spot it'] ?? '');

  final String name;
  final Category category;
  final String group;
  final String means, example, catchIt, notToBeConfusedWith, spotIt;
  final String? evidence;

  /// Where to check [evidence]: a citation, and its address when there is one.
  final String? source, sourceUrl;

  static final _link = RegExp(r'\s*<(https?://[^>]+)>');
  static String? _citation(String? s) => s?.replaceFirst(_link, '');

  /// A scenario that is one plain quotation reads better without its marks.
  static String _unquote(String s) {
    if (s.length < 2 || !s.startsWith('"') || !s.endsWith('"')) return s;
    final inner = s.substring(1, s.length - 1);
    return inner.contains('"') ? s : inner;
  }
}

enum Category {
  fallacy('Fallacies', 'Logical fallacies'),
  bias('Biases', 'Biases and thinking traps');

  const Category(this.label, this.heading);
  final String label;

  /// The `# ` heading that starts this category in cards.md.
  final String heading;
}

/// Reads the deck: `# category`, `## group`, `### name`, then `- **Field:** value` lines.
/// Anything before the first category heading is notes for whoever edits the file.
List<Flashcard> parseCards(String source) {
  final cards = <Flashcard>[];
  final field = RegExp(r'^- \*\*(.+?):\*\*\s*(.*)$');
  Category? category;
  var group = '';
  String? name;
  var fields = <String, String>{};

  void finish() {
    if (name != null && category != null) {
      cards.add(Flashcard(name: name!, category: category, group: group, fields: fields));
    }
    name = null;
    fields = {};
  }

  for (final line in source.split('\n').map((l) => l.trimRight())) {
    if (line.startsWith('# ')) {
      finish();
      final heading = line.substring(2).trim();
      category = Category.values.where((c) => c.heading == heading).firstOrNull;
      group = '';
    } else if (line.startsWith('## ')) {
      finish();
      group = line.substring(3).trim();
    } else if (line.startsWith('### ')) {
      finish();
      name = line.substring(4).trim();
    } else if (name != null) {
      final m = field.firstMatch(line);
      if (m != null) fields[m.group(1)!] = m.group(2)!;
    }
  }
  finish();
  return cards;
}
