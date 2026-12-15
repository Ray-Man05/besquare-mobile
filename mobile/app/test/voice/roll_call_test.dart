import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/voice/roll_call.dart';

void main() {
  final rollCall = RollCall({
    'e1': 'Salmane Elouzi',
    'e2': 'Mohamed Aniss Hach',
    'e4': 'Rayane Jaouhari',
    'e6': 'Mohamed Benali',
    'e7': 'Hani Bennani',
    'e8': 'Nour Saidi',
  });

  RollCallState heard(String text, [RollCallState base = emptyRollCall]) =>
      rollCall.apply(base, text);

  test('a whole call in one transcript, in calling order', () {
    final state = heard(
      'Salmane Elouzi ? Présent ! Mohamed Aniss Hach… absent. Rayane Jaouhari',
    );

    expect(state.replies, {
      'e1': Reply.present,
      'e2': Reply.absent,
      'e4': Reply.none,
    });
    expect(state.replies.keys, ['e1', 'e2', 'e4']);
    expect(state.current, 'e4');
  });

  test('names survive partial calls and transcription errors', () {
    for (final (text, id) in [
      ('Elouzi', 'e1'), // nom seul
      ('Elouzi Salmane', 'e1'), // nom puis prénom
      ('Salman Elouzy', 'e1'), // une faute par mot
      ('el ouzi', 'e1'), // nom coupé en deux
      ('Jawhari', 'e4'), // deux fautes sur un nom de huit lettres
      ('Hache', 'e2'), // h muet
    ]) {
      expect(heard(text).current, id, reason: text);
    }
  });

  test('an ambiguous name calls nobody, so the answer is not credited', () {
    final ambiguous = heard('Mohamed ? présent');
    expect(ambiguous.replies, isEmpty);
    expect(ambiguous.current, isNull);
    expect(ambiguous.ambiguous, 'mohamed');

    final resolved = heard('Mohamed Benali présent', ambiguous);
    expect(resolved.replies, {'e6': Reply.present});
    expect(resolved.ambiguous, isNull);
  });

  test('common words are not taken for names', () {
    expect(heard('pour la suite on commence, bonjour à tous').replies, isEmpty);
  });

  test('answers: French, Darija, Arabic, and negations', () {
    final called = heard('Salmane Elouzi');
    for (final text in ['oui', 'ici', 'présente', "na'am", 'hna', 'حاضر']) {
      expect(heard(text, called).replies['e1'], Reply.present, reason: text);
    }
    for (final text in [
      'absent',
      'non',
      'pas là',
      'il est pas ici',
      'pas présent',
      'non pas présente',
    ]) {
      expect(heard(text, called).replies['e1'], Reply.absent, reason: text);
    }
    expect(heard('là', called).replies['e1'], Reply.none);
  });

  test('calling again keeps waiting, and a later answer wins', () {
    expect(heard('Hach… Hach').replies, {'e2': Reply.none});
    expect(heard('Hach… Hach présent').replies, {'e2': Reply.present});
    expect(heard('Elouzi absent Elouzi présent').replies, {
      'e1': Reply.present,
    });
  });

  test('an answer before any name is ignored', () {
    expect(heard('présent Salmane').replies, {'e1': Reply.none});
  });

  test('a first name that is also an answer word', () {
    expect(heard('Hani Bennani').current, 'e7');
    expect(heard('Elouzi hani').replies, {'e1': Reply.present});
  });

  test('a new listening session continues from the committed state', () {
    final first = heard('Salmane Elouzi');
    final second = heard('présent', first);

    expect(second.replies, {'e1': Reply.present});
    expect(first.replies, {'e1': Reply.none}, reason: 'base is not modified');
  });

  test('normalize strips case, accents, punctuation and apostrophes', () {
    expect(normalize("  Na'am, PRÉSENTE !  "), 'naam presente');
    expect(normalize('Œuvre—élève'), 'oeuvre eleve');
  });
}
