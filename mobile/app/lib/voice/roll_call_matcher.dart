/// Roster-constrained transcript matching for voice roll call.
///
/// The teacher calls students by their full names; students answer "présent"
/// (or the teacher says "absent"). The matcher works only against the session
/// roster, tolerates small transcription typos, and never guesses an ambiguous
/// name. Raw audio is never handled here: only the transcript text.
library;

import 'dart:math' as math;

enum VoiceReply { present, absent, none }

class VoiceMatch {
  final VoiceReply reply;

  /// 0..1 name match confidence (higher is better).
  final double score;

  const VoiceMatch({required this.reply, required this.score});
}

class RollCallResult {
  /// Matches keyed by student id (only students whose name was heard).
  final Map<String, VoiceMatch> matches;

  /// Heard names that matched more than one roster student (never auto-assigned).
  final List<String> ambiguousNames;

  const RollCallResult({
    required this.matches,
    required this.ambiguousNames,
  });
}

class RollCallMatcher {
  RollCallMatcher(Map<String, String> namesByStudentId)
    : _names = {
        for (final entry in namesByStudentId.entries)
          if (normalizeTokens(entry.value).isNotEmpty)
            entry.key: normalizeTokens(entry.value),
      };

  final Map<String, List<String>> _names;

  static const double _matchThreshold = 0.75;

  /// An inexact name is ambiguous when another student scores this close:
  /// "Alawi" is 0.92 from "Alami" and 0.85 from "Alaoui".
  static const double _ambiguityMargin = 0.1;

  /// The reply follows the name. Further away, it answers a name we did not
  /// recognise.
  static const int _replyWindow = 2;

  static const Map<String, String> _charMap = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
    // Arabic letter variants.
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ى': 'ي',
    'ة': 'ه',
    'ؤ': 'و',
    'ئ': 'ي',
  };

  static const List<List<String>> _presentPhrases = [
    ['present'],
    ['presente'],
    ['presentes'],
    ['oui'],
    ['hna'],
    ['ana', 'hna'],
  ];

  static const List<List<String>> _absentPhrases = [
    ['pas', 'present'],
    ['pas', 'presente'],
    ['absent'],
    ['absente'],
    ['absents'],
    ['non'],
  ];

  /// Lowercases, strips Latin accents and Arabic diacritics, removes
  /// punctuation, and returns normalized word tokens.
  static List<String> normalizeTokens(String input) {
    final mapped = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      mapped.write(_charMap[ch] ?? ch);
    }
    final noDiacritics = mapped
        .toString()
        .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    final cleaned = StringBuffer();
    for (final rune in noDiacritics.runes) {
      final keep =
          (rune >= 0x61 && rune <= 0x7a) || // a-z
          (rune >= 0x30 && rune <= 0x39) || // 0-9
          (rune >= 0x0600 && rune <= 0x06ff) || // Arabic
          rune == 0x20 ||
          rune == 0x09 ||
          rune == 0x0a ||
          rune == 0x0d;
      cleaned.writeCharCode(keep ? rune : 0x20);
    }
    return cleaned
        .toString()
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
  }

  RollCallResult match(String transcript) {
    final words = normalizeTokens(transcript);
    final matches = <String, VoiceMatch>{};
    final ambiguousNames = <String>[];

    if (words.isEmpty || _names.isEmpty) {
      return RollCallResult(matches: matches, ambiguousNames: ambiguousNames);
    }

    // Compare aussi le nom "compact" (sans espaces) : la reconnaissance vocale
    // coupe ou colle souvent les mots (« El Ouzi » vs « Elouzi », « Lab khati »).
    final compactNames = {
      for (final entry in _names.entries) entry.key: entry.value.join(),
    };
    var maxNameTokens = 1;
    for (final tokens in _names.values) {
      if (tokens.length > maxNameTokens) maxNameTokens = tokens.length;
    }
    final maxSpan = maxNameTokens + 2;

    // Find name occurrences left to right.
    final spans = <_NameSpan>[];
    var i = 0;
    while (i < words.length) {
      final bestByStudent = <String, _NameCandidate>{};
      for (var len = 1; len <= maxSpan && i + len <= words.length; len++) {
        final compact = words.sublist(i, i + len).join();
        for (final entry in compactNames.entries) {
          final name = entry.value;
          final maxLen = compact.length > name.length
              ? compact.length
              : name.length;
          final minLen = compact.length < name.length
              ? compact.length
              : name.length;
          if (maxLen == 0 || minLen / maxLen < 0.6) continue;
          final score = _tokenScore(compact, name);
          if (score < _matchThreshold) continue;
          final known = bestByStudent[entry.key];
          if (known == null || score > known.score) {
            bestByStudent[entry.key] = _NameCandidate(entry.key, len, score);
          }
        }
      }
      if (bestByStudent.isNotEmpty) {
        final ranked = bestByStudent.values.toList()
          ..sort((a, b) => b.score.compareTo(a.score));
        final best = ranked.first;
        final heard = words.sublist(i, i + best.length).join(' ');
        final margin = best.score == 1.0 ? 0.0 : _ambiguityMargin;
        if (ranked.length > 1 && best.score - ranked[1].score <= margin) {
          ambiguousNames.add(heard);
          spans.add(_NameSpan(i, i + best.length, null, 0));
        } else {
          spans.add(_NameSpan(i, i + best.length, best.studentId, best.score));
        }
        i += best.length;
        continue;
      }
      i++;
    }

    for (var s = 0; s < spans.length; s++) {
      final span = spans[s];
      final studentId = span.studentId;
      if (studentId == null) continue;
      final windowEnd = math.min(
        span.end + _replyWindow,
        s + 1 < spans.length ? spans[s + 1].start : words.length,
      );
      final reply = _replyIn(words, span.end, windowEnd);
      final existing = matches[studentId];
      final resolvedReply = reply == VoiceReply.none && existing != null
          ? existing.reply
          : reply;
      final score = existing == null
          ? span.score
          : (span.score > existing.score ? span.score : existing.score);
      matches[studentId] = VoiceMatch(reply: resolvedReply, score: score);
    }

    return RollCallResult(matches: matches, ambiguousNames: ambiguousNames);
  }

  static VoiceReply _replyIn(List<String> words, int start, int end) {
    for (var i = start; i < end; i++) {
      for (final phrase in _presentPhrases) {
        if (_phraseAt(words, i, end, phrase)) return VoiceReply.present;
      }
      for (final phrase in _absentPhrases) {
        if (_phraseAt(words, i, end, phrase)) return VoiceReply.absent;
      }
    }
    return VoiceReply.none;
  }

  static bool _phraseAt(
    List<String> words,
    int start,
    int end,
    List<String> phrase,
  ) {
    if (start + phrase.length > end) return false;
    for (var k = 0; k < phrase.length; k++) {
      if (words[start + k] != phrase[k]) return false;
    }
    return true;
  }

  static double _tokenScore(String a, String b) {
    if (a == b) return 1.0;
    final maxLen = a.length > b.length ? a.length : b.length;
    if (maxLen == 0) return 0.0;
    return 1.0 - _levenshtein(a, b) / maxLen;
  }

  static int _levenshtein(String a, String b) {
    final la = a.length;
    final lb = b.length;
    var prev = List<int>.generate(lb + 1, (index) => index);
    var curr = List<int>.filled(lb + 1, 0);
    for (var i = 1; i <= la; i++) {
      curr[0] = i;
      for (var j = 1; j <= lb; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final deletion = curr[j - 1] + 1;
        final insertion = prev[j] + 1;
        final substitution = prev[j - 1] + cost;
        curr[j] = deletion < insertion
            ? (deletion < substitution ? deletion : substitution)
            : (insertion < substitution ? insertion : substitution);
      }
      final swap = prev;
      prev = curr;
      curr = swap;
    }
    return prev[lb];
  }
}

class _NameCandidate {
  final String studentId;
  final int length;
  final double score;

  const _NameCandidate(this.studentId, this.length, this.score);
}

class _NameSpan {
  final int start;
  final int end;
  final String? studentId;
  final double score;

  const _NameSpan(this.start, this.end, this.studentId, this.score);
}
