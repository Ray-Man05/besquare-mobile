import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/voice/roll_call_matcher.dart';

void main() {
  final roster = {
    'e1': 'Salmane Elouzi',
    'e2': 'Mohamed Aniss Hach',
    'e3': 'Walid Idrissi Labkhati',
    'e4': 'Fatima Zahra Tazi',
  };

  RollCallMatcher matcher() => RollCallMatcher(roster);

  test('matches a called full name followed by présent', () {
    final result = matcher().match('Salmane Elouzi présent');

    expect(result.matches['e1']?.reply, VoiceReply.present);
    expect(result.matches['e1']?.score, greaterThan(0.9));
    expect(result.matches.length, 1);
    expect(result.ambiguousNames, isEmpty);
  });

  test('tolerates split or joined words from speech recognition', () {
    final split = matcher().match('Salmane El Ouzi présent');
    expect(split.matches['e1']?.reply, VoiceReply.present);

    final joined = matcher().match('Walid Idrissi Lab khati présent');
    expect(joined.matches['e3']?.reply, VoiceReply.present);

    final typo = matcher().match('Mohamed Anis Hach présent');
    expect(typo.matches['e2']?.reply, VoiceReply.present);

    final filler = matcher().match('Salmane euh Elouzi présent');
    expect(filler.matches['e1']?.reply, VoiceReply.present);
  });

  test('matches a called name without reply as heard but unconfirmed', () {
    final result = matcher().match('Salmane El Ouzi');
    expect(result.matches['e1']?.reply, VoiceReply.none);
  });

  test('normalizes accents, punctuation and case', () {
    final result = matcher().match('Élève : Salmane Elouzi, PRÉSENT !');

    expect(result.matches['e1']?.reply, VoiceReply.present);
  });

  test('tolerates small transcription typos in names', () {
    final result = matcher().match('Mohamad Aniss Hach present');

    expect(result.matches['e2']?.reply, VoiceReply.present);
    expect(result.matches['e2']?.score, greaterThan(0.75));
  });

  test('handles several students in one transcript', () {
    final result = matcher().match(
      'Salmane Elouzi présent Walid Idrissi Labkhati absent',
    );

    expect(result.matches['e1']?.reply, VoiceReply.present);
    expect(result.matches['e3']?.reply, VoiceReply.absent);
  });

  test('does not leak a reply to the previous student', () {
    final result = matcher().match(
      'Salmane Elouzi Walid Idrissi Labkhati présent',
    );

    expect(result.matches['e1']?.reply, VoiceReply.none);
    expect(result.matches['e3']?.reply, VoiceReply.present);
  });

  test('flags ambiguous names without guessing', () {
    final duplicates = {
      'a': 'Mohamed Ali',
      'b': 'Mohamed Ali',
    };

    final result = RollCallMatcher(duplicates).match('Mohamed Ali présent');

    expect(result.matches, isEmpty);
    expect(result.ambiguousNames, isNotEmpty);
  });

  test('flags an inexact name that is close to two students', () {
    final result = RollCallMatcher({
      'a': 'Mohamed Alami',
      'b': 'Mohamed Alaoui',
    }).match('Mohamed Alawi présent');

    expect(result.matches, isEmpty);
    expect(result.ambiguousNames, ['mohamed alawi']);
  });

  test('does not take the reply of an unrecognised name', () {
    final result = matcher().match(
      'Fatima Zahra Tazi. Habib Wadriri présent',
    );

    expect(result.matches['e4']?.reply, VoiceReply.none);
  });

  test('« pas présente » is an absence', () {
    final result = matcher().match('Fatima Zahra Tazi pas présente');

    expect(result.matches['e4']?.reply, VoiceReply.absent);
  });

  test('ignores names outside the roster or partial first names', () {
    final result = matcher().match('Mohamed présent John Doe présent');

    expect(result.matches, isEmpty);
    expect(result.ambiguousNames, isEmpty);
  });

  test('supports Arabic names with diacritics', () {
    final arabic = {'a1': 'يوسف العمراني'};
    final result = RollCallMatcher(
      arabic,
    ).match('يُوسُف العمراني présent');

    expect(result.matches['a1']?.reply, VoiceReply.present);
  });

  test('empty transcript returns no matches', () {
    final result = matcher().match('   ');

    expect(result.matches, isEmpty);
    expect(result.ambiguousNames, isEmpty);
  });
}
