/// What the words typed into capture mean once the person has decided about
/// each chip (P3-T12): which tokens become fields, which stay in the title,
/// and the rules that keep the title from ever being empty or guessed.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/capture/capture_interpret.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart' show TfTokenState, TfTokenType;

/// Monday 2 November 2026, 09:00.
final _parser = TaskParser(clock: () => DateTime(2026, 11, 2, 9));
final _today = LocalDate(2026, 11, 2);

ParseResult parse(
  String text, {
  List<String>? projects = const ['Launch', 'Landing', 'Garden'],
  List<String>? tags = const ['phone'],
}) =>
    _parser.parse(text, projectNames: projects, knownTags: tags);

ParsedToken first(ParseResult r, TokenType t) => r.tokens.firstWhere(
      (x) => x.type == t,
      orElse: () => throw StateError('no $t in ${r.tokens}'),
    );

void main() {
  group('a whole sentence', () {
    test('every kind of token becomes its field and the title is what is left',
        () {
      final r = parse(
        'Call Sam tomorrow at 4pm p2 +Garden @phone #health ~30m',
      );
      final i = interpret(r, ChipDecisions.none);
      expect(i.title, 'Call Sam');
      expect(i.due, _today.addDays(1));
      expect(i.timeMinute, 16 * 60);
      expect(i.priority, Priority.high);
      expect(i.project?.name, 'Garden');
      expect(i.project?.isNew, isFalse);
      expect(i.tagNames, ['phone']);
      expect(i.category, 'health');
      expect(i.estimateMinutes, 30);
      expect(i.recurrence, isNull);
      expect(i.hasTitle, isTrue);
      expect(i.applied, hasLength(r.tokens.length));
    });

    test('a repeat phrase is a hint, with its words out of the title', () {
      final i = interpret(
        parse('Water the plants every weekday'),
        ChipDecisions.none,
      );
      expect(i.title, 'Water the plants');
      expect(i.recurrence?.frequency, Frequency.weekdays);
    });

    test('text with nothing to find is just the title', () {
      final i = interpret(parse('Buy milk'), ChipDecisions.none);
      expect(i.title, 'Buy milk');
      expect(i.applied, isEmpty);
      expect(i.due, isNull);
    });

    test('an unparseable date is plain title text, never an error', () {
      final i = interpret(
        parse('Pay rent on the 45th of Smarch'),
        ChipDecisions.none,
      );
      expect(i.title, 'Pay rent on the 45th of Smarch');
      expect(i.due, isNull);
    });

    test('a verb that looks like a month stays text', () {
      final i = interpret(parse('may I have a word'), ChipDecisions.none);
      expect(i.title, 'may I have a word');
      expect(i.due, isNull);
    });
  });

  group('rejecting', () {
    test('a rejected token keeps its words in the title', () {
      final r = parse('Buy milk tomorrow');
      final date = first(r, TokenType.date);
      final i = interpret(r, ChipDecisions.none.reject([date]));
      expect(i.title, 'Buy milk tomorrow');
      expect(i.due, isNull);
      expect(i.applied, isEmpty);
    });

    test('rejecting one chip leaves the others applied', () {
      final r = parse('Buy milk tomorrow p1');
      final i = interpret(
        r,
        ChipDecisions.none.reject([first(r, TokenType.priority)]),
      );
      expect(i.title, 'Buy milk p1');
      expect(i.due, _today.addDays(1));
      expect(i.priority, isNull);
    });

    test('restoring a rejected chip applies it again', () {
      final r = parse('Buy milk tomorrow');
      final date = first(r, TokenType.date);
      final back = ChipDecisions.none.reject([date]).restore(date);
      expect(chipStateOf(date, back), TfTokenState.detected);
      expect(interpret(r, back).due, _today.addDays(1));
    });

    test('the state of a chip follows what was done to it', () {
      final r = parse('Buy milk tomorrow');
      final date = first(r, TokenType.date);
      expect(chipStateOf(date, ChipDecisions.none), TfTokenState.detected);
      expect(chipStateOf(date, ChipDecisions.none.confirm(date)),
          TfTokenState.confirmed);
      expect(chipStateOf(date, ChipDecisions.none.reject([date])),
          TfTokenState.rejected);
      // Rejecting a confirmed one wins; confirming a rejected one restores.
      expect(
        chipStateOf(date, ChipDecisions.none.confirm(date).reject([date])),
        TfTokenState.rejected,
      );
      expect(
        chipStateOf(date, ChipDecisions.none.reject([date]).confirm(date)),
        TfTokenState.confirmed,
      );
    });

    test('decisions about words that are gone are forgotten', () {
      final r = parse('Buy milk tomorrow');
      final date = first(r, TokenType.date);
      final d = ChipDecisions.none.reject([date]);
      expect(d.keepOnly(r.tokens).rejected, isNotEmpty);
      // The word is deleted, then typed again: its chip is offered afresh.
      final gone = d.keepOnly(parse('Buy milk').tokens);
      expect(gone.rejected, isEmpty);
      expect(
        chipStateOf(
          first(parse('Buy milk tomorrow'), TokenType.date),
          gone,
        ),
        TfTokenState.detected,
      );
    });

    test('a chip keeps its state while the text around it changes', () {
      final a = first(parse('Buy milk tomorrow'), TokenType.date);
      final b = first(parse('Please buy more milk, TOMORROW'), TokenType.date);
      expect(tokenKey(a), tokenKey(b));
    });
  });

  group('choices the person has to make', () {
    test('an ambiguous time is left in the title until it is confirmed', () {
      final r = parse('Call Sam at 5');
      final time = first(r, TokenType.time);
      expect(time.ambiguous, isTrue);
      expect(needsChoice(time), isTrue);
      expect(chipStateOf(time, ChipDecisions.none), TfTokenState.ambiguous);
      final before = interpret(r, ChipDecisions.none);
      expect(before.timeMinute, isNull);
      expect(before.title, 'Call Sam at 5');
      final after = interpret(r, ChipDecisions.none.confirm(time));
      expect(after.timeMinute, time.value);
      expect(after.title, 'Call Sam');
    });

    test('a project that fits two names asks, then uses the one picked', () {
      final r = parse('Plan it +La');
      final project = first(r, TokenType.project);
      expect(project.match, TokenMatch.ambiguous);
      expect(project.candidates, containsAll(['Launch', 'Landing']));
      expect(chipStateOf(project, ChipDecisions.none), TfTokenState.ambiguous);
      expect(interpret(r, ChipDecisions.none).project, isNull);
      expect(interpret(r, ChipDecisions.none).title, 'Plan it +La');
      final picked = interpret(
        r,
        ChipDecisions.none.confirm(project, projectName: 'Landing'),
      );
      expect(picked.project?.name, 'Landing');
      expect(picked.project?.isNew, isFalse);
      expect(picked.title, 'Plan it');
    });

    test('a project that exists nowhere offers to create it', () {
      final r = parse('Plan it +"Brand New"');
      final project = first(r, TokenType.project);
      expect(project.match, TokenMatch.unknown);
      expect(interpret(r, ChipDecisions.none).project, isNull);
      final made = interpret(r, ChipDecisions.none.confirm(project));
      expect(made.project?.name, 'Brand New');
      expect(made.project?.isNew, isTrue);
      expect(made.title, 'Plan it');
    });

    test('an unknown tag is made with the task without asking', () {
      final r = parse('Ring @mum');
      final i = interpret(r, ChipDecisions.none);
      expect(i.tagNames, ['mum']);
      expect(i.title, 'Ring');
    });

    test('names are matched without being checked when no list is given', () {
      final r = parse('Plan it +Whatever', projects: null);
      final project = first(r, TokenType.project);
      expect(project.match, TokenMatch.notChecked);
      expect(needsChoice(project), isFalse);
      expect(interpret(r, ChipDecisions.none).project?.name, 'Whatever');
    });
  });

  group('the title is never invented', () {
    test('only tokens leaves an empty title, so there is nothing to save', () {
      final i = interpret(parse('tomorrow p1'), ChipDecisions.none);
      expect(i.title, isEmpty);
      expect(i.hasTitle, isFalse);
      expect(i.due, _today.addDays(1));
    });

    test('rejecting the chips of such a text makes the words the title', () {
      final r = parse('tomorrow p1');
      final i = interpret(r, ChipDecisions.none.reject(r.tokens));
      expect(i.title, 'tomorrow p1');
      expect(i.hasTitle, isTrue);
    });

    test('whitespace around removed words is tidied', () {
      final i = interpret(
        parse('  Buy   milk   tomorrow   '),
        ChipDecisions.none,
      );
      expect(i.title, 'Buy milk');
    });
  });

  group('how a token is drawn', () {
    test('every token type has a chip type, a category borrows the tag glyph',
        () {
      for (final t in TokenType.values) {
        expect(chipTypeOf(t), isA<TfTokenType>());
      }
      expect(chipTypeOf(TokenType.category), TfTokenType.tag);
      expect(chipTypeOf(TokenType.date), TfTokenType.date);
      expect(chipTypeOf(TokenType.recurrence), TfTokenType.recurrence);
    });

    test('digits typed in another script are read as digits', () {
      final i = interpret(parse('Call ~٣٠m'), ChipDecisions.none);
      expect(i.estimateMinutes, 30);
      expect(i.title, 'Call');
    });
  });
}
