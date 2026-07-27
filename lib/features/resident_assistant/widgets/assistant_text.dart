/// Restores obvious word boundaries in assistant text that arrived glued
/// together, without rewriting already well-formed text.
///
/// This is deliberately presentation-only. The API response and persisted
/// assistant message remain unchanged.
String normalizeAssistantText(String input) {
  if (input.isEmpty || !RegExp(r'[A-Za-z]').hasMatch(input)) return input;

  final protected = <String, String>{};
  var text = input;

  text = text.replaceAllMapped(
    RegExp(r'(?:https?://|www\.)[^\s<>()]+|[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}'),
    (match) {
      final key = '\uE000${protected.length}\uE001';
      protected[key] = match.group(0)!;
      return key;
    },
  );
  text = text.replaceAllMapped(
    RegExp(r'\b[A-Za-z0-9]+[-_][A-Za-z0-9_-]+\b'),
    (match) {
      final key = '\uE000${protected.length}\uE001';
      protected[key] = match.group(0)!;
      return key;
    },
  );

  // Punctuation commonly loses its following separator in compact model
  // output. Do not touch markdown markers or line breaks.
  text = text.replaceAllMapped(
    RegExp(r'([.!?,;:])(?=[A-Za-z])'),
    (match) => '${match.group(1)} ',
  );

  // Preserve intentional markdown and existing spaces while splitting only
  // contiguous ASCII word runs that can be safely recognized.
  text = text.replaceAllMapped(RegExp(r'[A-Za-z]{7,}'), (match) {
    return _segmentWordRun(match.group(0)!);
  });

  // Handle the common number-to-word boundary ("1recent"), but leave IDs,
  // URLs, emails, decimals, and other mixed identifiers protected/untouched.
  text = text.replaceAllMapped(
    RegExp(r'(?<=[A-Za-z])([0-9]+)(?=[A-Za-z])'),
    (match) => ' ${match.group(1)} ',
  );
  text = text.replaceAllMapped(
    RegExp(r'(?<=[a-z])(?=[A-Z])'),
    (_) => ' ',
  );

  for (final entry in protected.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  return text;
}

const _assistantWords = <String>{
  'a', 'about', 'after', 'all', 'an', 'and', 'announcement', 'announcements',
  'any', 'are', 'assist', 'at', 'available', 'building', 'can', 'community',
  'could', 'day', 'details', 'for', 'from', 'further', 'have', 'hello', 'help',
  'here', 'hi', 'how', 'i', 'in', 'information', 'is', 'it', 'item', 'latest',
  'let', 'me',
  'more', 'need', 'new', 'next', 'no', 'of', 'on', 'or', 'please', 'recent',
  'one', 'reservation', 'reservations', 'request', 'the', 'there', 'this', 'to',
  'today', 'towers', 'updated', 'was', 'what', 'when', 'where', 'with', 'you',
  'your', 'would', 'like', 'share', 'sunset', 're', 'reza',
};

String _segmentWordRun(String run) {
  final lower = run.toLowerCase();
  final memo = <int, List<String>?>{};

  List<String>? solve(int offset) {
    if (offset == lower.length) return const [];
    if (memo.containsKey(offset)) return memo[offset];

    List<String>? best;
    for (var end = offset + 1; end <= lower.length; end++) {
      final word = lower.substring(offset, end);
      if (!_assistantWords.contains(word)) continue;
      final remainder = solve(end);
      if (remainder == null) continue;
      final candidate = [word, ...remainder];
      if (best == null || candidate.length < best.length) best = candidate;
    }
    memo[offset] = best;
    return best;
  }

  final words = solve(0);
  if (words == null || words.length < 2) return run;

  var cursor = 0;
  return words.map((word) {
    final original = run.substring(cursor, cursor + word.length);
    cursor += word.length;
    return original;
  }).join(' ');
}
