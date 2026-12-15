/// Appel vocal libre : l'enseignant appelle les étudiants dans l'ordre de son choix,
/// l'étudiant répond « présent », ou l'enseignant dit « absent ». Lecture de la
/// transcription de la reconnaissance vocale, sans dépendance à Flutter.
library;

import 'dart:math' as math;

/// Où en est un étudiant appelé : présent, absent, ou appelé sans réponse.
enum Reply { present, absent, none }

/// Appels compris jusqu'ici. [replies] suit l'ordre des premiers appels ; [current]
/// est le dernier étudiant appelé, celui à qui va la prochaine réponse ;
/// [ambiguous] est le dernier nom entendu qui désigne plusieurs étudiants.
typedef RollCallState = ({
  Map<String, Reply> replies,
  String? current,
  String? ambiguous,
});

const RollCallState emptyRollCall = (
  replies: <String, Reply>{},
  current: null,
  ambiguous: null,
);

/// Liste d'appel d'une séance : reconnaît dans la transcription les noms des
/// étudiants et les réponses qui les suivent.
class RollCall {
  /// [names] : nom complet de chaque étudiant, par identifiant.
  RollCall(Map<String, String> names)
    : _names = {for (final e in names.entries) e.key: _words(e.value)};

  final Map<String, List<String>> _names;

  /// [base] complété par [heard], tout ce qu'a transcrit l'écoute en cours : la
  /// transcription partielle est relue en entier, car la reconnaissance corrige
  /// souvent ses premiers mots.
  RollCallState apply(RollCallState base, String heard) {
    final words = _words(heard);
    final replies = {...base.replies};
    var current = base.current, ambiguous = base.ambiguous;
    var i = 0;
    while (i < words.length) {
      final name = _nameAt(words, i);
      final reply = _replyAt(words, i);
      // Un mot seul qui est aussi une réponse (le prénom « Hani ») vaut réponse.
      if (name != null && (name.length > 1 || reply == null)) {
        // Un nom ambigu n'appelle personne : la réponse qui suit ne compte pas.
        current = name.id;
        ambiguous = name.id == null
            ? words.skip(i).take(name.length).join(' ')
            : null;
        if (name.id case final id?) replies.putIfAbsent(id, () => Reply.none);
        i += name.length;
      } else if (reply != null) {
        if (current != null) replies[current] = reply.reply;
        i += reply.length;
      } else {
        i++;
      }
    }
    return (replies: replies, current: current, ambiguous: ambiguous);
  }

  // L'étudiant dont le nom commence au mot [i] : celui dont on reconnaît le plus de
  // mots ; id null en cas d'égalité (deux « Mohamed »).
  ({String? id, int length})? _nameAt(List<String> words, int i) {
    String? best;
    var bestMatched = 0, bestLength = 0, tie = false;
    for (final MapEntry(key: id, value: name) in _names.entries) {
      final (:matched, :length) = _match(words, i, name);
      if (matched > bestMatched) {
        (best, bestMatched, bestLength, tie) = (id, matched, length, false);
      } else if (matched > 0 && matched == bestMatched) {
        tie = true;
      }
    }
    if (best == null) return null;
    return (id: tie ? null : best, length: bestLength);
  }
}

// Mots de [name] retrouvés à la suite à partir de [i], dans n'importe quel ordre
// (« Elouzi Salmane ») ; un mot du nom peut avoir été coupé en deux (« el ouzi »).
({int matched, int length}) _match(
  List<String> words,
  int i,
  List<String> name,
) {
  final left = [...name];
  var j = i;
  while (j < words.length && left.isNotEmpty) {
    final one = left.indexWhere((w) => _similar(words[j], w));
    if (one >= 0) {
      left.removeAt(one);
      j += 1;
      continue;
    }
    final joined = j + 1 < words.length ? words[j] + words[j + 1] : null;
    final two = joined == null
        ? -1
        : left.indexWhere((w) => _similar(joined, w));
    if (two < 0) break;
    left.removeAt(two);
    j += 2;
  }
  return (matched: name.length - left.length, length: j - i);
}

// Tolérance aux fautes de transcription, assez stricte pour que les mots courants
// ne passent pas pour des noms (« pour » n'est pas « Nour ») : au moins quatre
// lettres, même initiale (h muet ignoré), une faute, deux à partir de huit lettres.
bool _similar(String heard, String name) {
  if (heard == name) return true;
  if (heard.length < 4 || name.length < 4) return false;
  if (_initial(heard) != _initial(name)) return false;
  return _distance(heard, name) <= (name.length >= 8 ? 2 : 1);
}

String _initial(String word) =>
    word.length > 1 && word.startsWith('h') ? word[1] : word[0];

// Distance d'édition (Levenshtein).
int _distance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final row = List<int>.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final substitution = previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      row[j] = math.min(substitution, math.min(previous[j], row[j - 1]) + 1);
    }
    previous = row;
  }
  return previous[b.length];
}

// « là » seul n'y figure pas : normalisé en « la », il se confond avec l'article.
const _presentWords = {
  'present',
  'presente',
  'oui',
  'ici',
  'hna',
  'hani',
  'hadir',
  'hader',
  'naam',
  'na3am',
  'yes',
  'here',
  'حاضر',
  'هنا',
  'نعم',
};

const _absentWords = {'non', 'absent', 'absente'};

// Réponse au mot [i] ; « pas là », « pas ici », « pas présent » valent absent.
({Reply reply, int length})? _replyAt(List<String> words, int i) {
  final word = words[i];
  final next = i + 1 < words.length ? words[i + 1] : null;
  if (word == 'pas' && (next == 'la' || _presentWords.contains(next))) {
    return (reply: Reply.absent, length: 2);
  }
  if (_absentWords.contains(word)) return (reply: Reply.absent, length: 1);
  if (_presentWords.contains(word)) return (reply: Reply.present, length: 1);
  return null;
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ÿ': 'y',
  'œ': 'oe',
  'æ': 'ae',
};

final _marks = RegExp(r'\p{M}', unicode: true);
final _apostrophes = RegExp('[\'’]');
final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Minuscules sans accents ni ponctuation, mots séparés par une espace.
/// Les apostrophes disparaissent sans couper le mot (« na'am » → « naam »).
String normalize(String text) => text
    .toLowerCase()
    .split('')
    .map((c) => _accents[c] ?? c)
    .join()
    .replaceAll(_marks, '')
    .replaceAll(_apostrophes, '')
    .replaceAll(_separators, ' ')
    .trim();

List<String> _words(String text) => [
  for (final word in normalize(text).split(' '))
    if (word.isNotEmpty) word,
];
