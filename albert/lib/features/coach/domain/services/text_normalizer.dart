import 'package:diacritic/diacritic.dart';

String _stem(String t) => (t.length > 3 && t.endsWith('s') && !t.endsWith('ss'))
    ? t.substring(0, t.length - 1)
    : t;

List<String> tokenize(String input) => removeDiacritics(input.toLowerCase())
    .split(RegExp(r'[^a-z0-9]+'))
    .where((t) => t.isNotEmpty)
    .map(_stem)
    .toList();

String normalizePhrase(String input) => tokenize(input).join(' ');

Set<String> grams(List<String> tokens) => {
      ...tokens,
      for (var i = 0; i < tokens.length - 1; i++)
        '${tokens[i]} ${tokens[i + 1]}',
      for (var i = 0; i < tokens.length - 2; i++)
        '${tokens[i]} ${tokens[i + 1]} ${tokens[i + 2]}',
    };
