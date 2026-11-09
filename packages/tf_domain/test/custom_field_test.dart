import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

void main() {
  group('kinds', () {
    test('db values round trip and the three merged types exist', () {
      for (final k in CustomFieldKind.values) {
        expect(CustomFieldKind.fromDb(k.dbValue), k);
      }
      expect(CustomFieldKind.fromDb('world_clock'), CustomFieldKind.worldClock);
      expect(CustomFieldKind.fromDb('location'), CustomFieldKind.location);
      expect(CustomFieldKind.fromDb('button'), CustomFieldKind.button);
      expect(CustomFieldKind.fromDb('nope'), isNull);
      expect(CustomFieldKind.values, hasLength(10));
    });
  });

  group('parseInput', () {
    test('text keeps words and treats blank as cleared', () {
      expect(
          parseFieldInput(CustomFieldKind.text, ' hi '), const FieldOk('"hi"'));
      expect(parseFieldInput(CustomFieldKind.text, '  '), const FieldCleared());
    });

    test('number accepts decimals and rejects words', () {
      expect(
          parseFieldInput(CustomFieldKind.number, '12'), const FieldOk('12'));
      expect(
          parseFieldInput(CustomFieldKind.number, '2.5'), const FieldOk('2.5'));
      expect(parseFieldInput(CustomFieldKind.number, '1e400'),
          const FieldInvalid(FieldProblem.notANumber));
      expect(parseFieldInput(CustomFieldKind.number, 'abc'),
          const FieldInvalid(FieldProblem.notANumber));
      expect(parseFieldInput(CustomFieldKind.number, ''), const FieldCleared());
    });

    test('url adds https to a bare host and rejects spaces and odd schemes',
        () {
      expect(parseFieldInput(CustomFieldKind.url, 'example.com/a'),
          const FieldOk('"https://example.com/a"'));
      expect(parseFieldInput(CustomFieldKind.url, 'http://x.org'),
          const FieldOk('"http://x.org"'));
      expect(parseFieldInput(CustomFieldKind.url, 'javascript:alert(1)'),
          const FieldInvalid(FieldProblem.notAUrl));
      expect(parseFieldInput(CustomFieldKind.url, 'not a url'),
          const FieldInvalid(FieldProblem.notAUrl));
    });

    test('date needs a real calendar day', () {
      expect(parseFieldInput(CustomFieldKind.date, '2026-02-28'),
          const FieldOk('"2026-02-28"'));
      expect(parseFieldInput(CustomFieldKind.date, '2026-02-30'),
          const FieldInvalid(FieldProblem.notADate));
    });

    test('rating is a whole number from 1 to 5, zero clears', () {
      expect(parseFieldInput(CustomFieldKind.rating, '3'), const FieldOk('3'));
      expect(parseFieldInput(CustomFieldKind.rating, '6'),
          const FieldInvalid(FieldProblem.outOfRange));
      expect(
          parseFieldInput(CustomFieldKind.rating, '0'), const FieldCleared());
    });

    test('select must be one of the options', () {
      expect(parseFieldInput(CustomFieldKind.select, 'B', options: ['A', 'B']),
          const FieldOk('"B"'));
      expect(parseFieldInput(CustomFieldKind.select, 'C', options: ['A', 'B']),
          const FieldInvalid(FieldProblem.notAnOption));
    });
  });

  group('validate', () {
    test('a stored value that no longer fits is reported, not thrown', () {
      expect(validateFieldValue(CustomFieldKind.number, '"x"'),
          FieldProblem.notANumber);
      expect(validateFieldValue(CustomFieldKind.checkbox, 'true'), isNull);
      expect(validateFieldValue(CustomFieldKind.checkbox, '3'),
          FieldProblem.wrongShape);
      expect(validateFieldValue(CustomFieldKind.text, '{bad'),
          FieldProblem.wrongShape);
      expect(validateFieldValue(CustomFieldKind.select, '"Z"', options: ['A']),
          FieldProblem.notAnOption);
      expect(validateFieldValue(CustomFieldKind.rating, '9'),
          FieldProblem.outOfRange);
      expect(validateFieldValue(CustomFieldKind.date, '"2026-13-01"'),
          FieldProblem.notADate);
    });
  });

  group('world clock', () {
    test('encodes zone and label, decodes damaged input to null', () {
      final v = WorldClockValue(zone: 'Asia/Karachi', label: 'Karachi');
      expect(WorldClockValue.decode(v.encode()), v);
      expect(WorldClockValue.decode('"Asia/Karachi"'), isNull);
      expect(WorldClockValue.decode('{"zone":""}'), isNull);
      expect(
          validateFieldValue(CustomFieldKind.worldClock, v.encode()), isNull);
    });
  });

  group('location', () {
    test('address only, or with coordinates in range', () {
      final a = LocationValue(address: '12 Main St');
      expect(LocationValue.decode(a.encode()), a);
      final b = LocationValue(address: 'x', lat: 31.5, lng: 74.3);
      expect(LocationValue.decode(b.encode()), b);
      expect(LocationValue.decode('{"address":"x","lat":95,"lng":0}'), isNull);
      expect(LocationValue.decode('{"address":" "}'), isNull);
      expect(LocationValue.decode('{"address":"x","lat":1}'), isNull);
    });

    test('opens as a geo uri, never a Google Maps link', () {
      expect(LocationValue(address: 'Café Rue 5').geoUri().toString(),
          'geo:0,0?q=Caf%C3%A9%20Rue%205');
      expect(
          LocationValue(address: 'x', lat: 31.5, lng: 74.3).geoUri().toString(),
          startsWith('geo:31.5,74.3'));
      final web = LocationValue(address: 'a b').webUri().toString();
      expect(web, startsWith('https://www.openstreetmap.org/'));
      expect(web, isNot(contains('google')));
    });
  });

  group('button', () {
    test('the four actions of the old app, a label and a click count', () {
      expect(ButtonAction.values.map((a) => a.dbValue),
          ['complete', 'notify', 'log', 'duplicate']);
      final spec = ButtonSpec(action: ButtonAction.log, label: 'Log it');
      expect(ButtonSpec.decode(spec.encode()), spec);
      expect(ButtonSpec.decode('{"action":"explode","label":"x"}'), isNull);
      expect(ButtonSpec.decode('[]'), isNull);
    });

    test('clicks count up and survive damaged values', () {
      expect(buttonClicks(null), 0);
      expect(buttonClicks('{"clicks":2}'), 2);
      expect(buttonClicks('garbage'), 0);
      expect(
          nextButtonValue('{"clicks":2}', 1000), '{"clicks":3,"lastAt":1000}');
      expect(nextButtonValue(null, 5), '{"clicks":1,"lastAt":5}');
    });
  });

  group('field options', () {
    test('select options are trimmed, unique and non-blank', () {
      expect(encodeSelectOptions([' A ', 'a', 'B', '', 'A']), '["A","a","B"]');
      expect(decodeSelectOptions('["A","B"]'), ['A', 'B']);
      expect(decodeSelectOptions('nonsense'), isEmpty);
    });
  });
}
