import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

String delta(List<Object> ops) => jsonEncode(ops);

Map<String, Object> text(String s, [Map<String, Object>? attrs]) => {
  'insert': s,
  if (attrs != null) 'attributes': attrs,
};

void main() {
  group('delta reader', () {
    test('the empty body is one empty paragraph', () {
      final doc = NoteDocument.parse(emptyDeltaBody);
      expect(doc.blocks, hasLength(1));
      expect(doc.isEmpty, isTrue);
      expect(doc.wordCount, 0);
      expect(doc.plainText, '');
    });

    test('block attributes ride on the newline', () {
      final doc = NoteDocument.parse(
        delta([
          text('Title'),
          text('\n', {'header': 2}),
          text('item one'),
          text('\n', {'list': 'bullet'}),
          text('first'),
          text('\n', {'list': 'ordered', 'indent': 1}),
          text('done'),
          text('\n', {'list': 'checked'}),
          text('todo'),
          text('\n', {'list': 'unchecked'}),
          text('wise'),
          text('\n', {'blockquote': true}),
          text('code()'),
          text('\n', {'code-block': true}),
          text('plain\n'),
        ]),
      );
      expect(doc.blocks.map((b) => b.kind), [
        BlockKind.heading,
        BlockKind.bullet,
        BlockKind.ordered,
        BlockKind.checklist,
        BlockKind.checklist,
        BlockKind.quote,
        BlockKind.code,
        BlockKind.paragraph,
      ]);
      expect(doc.blocks[0].level, 2);
      expect(doc.blocks[2].indent, 1);
      expect(doc.blocks[3].checked, isTrue);
      expect(doc.blocks[4].checked, isFalse);
    });

    test('a multi-line insert gives one block per line', () {
      final doc = NoteDocument.parse(delta([text('a\nb\n\nc\n')]));
      expect(doc.blocks.map((b) => b.text), ['a', 'b', '', 'c']);
      expect(doc.plainText, 'a\nb\n\nc');
    });

    test('a body without a final newline still yields its last line', () {
      final doc = NoteDocument.parse(delta([text('one\ntwo')]));
      expect(doc.plainText, 'one\ntwo');
    });

    test('inline formatting does not change the text', () {
      final doc = NoteDocument.parse(
        delta([
          text('bold', {'bold': true}),
          text(' and '),
          text('italic', {'italic': true}),
          text('\n'),
        ]),
      );
      expect(doc.plainText, 'bold and italic');
    });

    test('a divider is its own block and adds no text or words', () {
      final doc = NoteDocument.parse(
        delta([
          text('above\n'),
          {
            'insert': {'divider': 'hr'},
          },
          text('below\n'),
        ]),
      );
      expect(doc.blocks.map((b) => b.kind), [
        BlockKind.paragraph,
        BlockKind.divider,
        BlockKind.paragraph,
      ]);
      expect(doc.plainText, 'above\nbelow');
      expect(doc.wordCount, 2);
    });

    test('a divider mid-line closes the line first', () {
      final doc = NoteDocument.parse(
        delta([
          text('lead'),
          {
            'insert': {'divider': 'hr'},
          },
        ]),
      );
      expect(doc.blocks.map((b) => b.kind), [
        BlockKind.paragraph,
        BlockKind.divider,
      ]);
    });

    test('unknown embeds are ignored', () {
      final doc = NoteDocument.parse(
        delta([
          {
            'insert': {'image': 'x.png'},
          },
          text('caption\n'),
        ]),
      );
      expect(doc.plainText, 'caption');
    });

    test('a note holding only a link card is not empty', () {
      final doc = NoteDocument.parse(
        delta([
          {
            'insert': {'note': 'abc'},
          },
          text('\n'),
        ]),
      );
      expect(doc.isEmpty, isFalse);
    });

    test('malformed bodies are rejected, not half-read', () {
      expect(() => NoteDocument.parse('not json'), throwsFormatException);
      expect(() => NoteDocument.parse('{"insert":"x"}'), throwsFormatException);
      expect(() => NoteDocument.parse('[1]'), throwsFormatException);
      expect(() => NoteDocument.parse('[{"retain":3}]'), throwsFormatException);
      expect(() => NoteDocument.parse('[{"insert":5}]'), throwsFormatException);
      expect(NoteDocument.tryParse('not json'), isNull);
    });

    test('an unknown format tag is read as plain text', () {
      final doc = NoteDocument.parse(
        '# Heading\nsome words',
        format: 'markdown',
      );
      expect(doc.wordCount, 3);
    });

    test('deltaFromPlainText round trips', () {
      final body = deltaFromPlainText('one two\nthree');
      expect(NoteDocument.parse(body).plainText, 'one two\nthree');
      expect(NoteDocument.parse(deltaFromPlainText('x\n')).plainText, 'x');
    });
  });

  group('outline and checklist', () {
    final doc = NoteDocument.parse(
      delta([
        text('Plan'),
        text('\n', {'header': 1}),
        text('   '),
        text('\n', {'header': 2}),
        text('Step'),
        text('\n', {'header': 2}),
        text('a'),
        text('\n', {'list': 'checked'}),
        text('b'),
        text('\n', {'list': 'checked'}),
        text('c'),
        text('\n', {'list': 'unchecked'}),
      ]),
    );

    test('headings skip blank ones', () {
      expect(doc.headings.map((h) => (h.level, h.text)), [
        (1, 'Plan'),
        (2, 'Step'),
      ]);
    });

    test('checklist progress', () {
      expect((doc.checklist.done, doc.checklist.total), (2, 3));
      expect(doc.checklist.percent, 66);
      expect(doc.checklist.isComplete, isFalse);
    });

    test('no checklist items is not complete', () {
      final none = NoteDocument.parse(emptyDeltaBody);
      expect(none.checklist.isComplete, isFalse);
      expect(none.checklist.percent, 0);
    });
  });

  group('word count', () {
    test('basic English', () {
      expect(countWords(''), 0);
      expect(countWords('   \n\t'), 0);
      expect(countWords('one'), 1);
      expect(countWords('one two  three\nfour'), 4);
    });

    test('punctuation does not make words', () {
      expect(countWords('Hello, world! ... -- ?'), 2);
    });

    test('apostrophes, hyphens and numbers stay inside a word', () {
      expect(countWords("don't stop"), 2);
      expect(countWords('it’s'), 1);
      expect(countWords('well-known fact'), 2);
      expect(countWords('3.14 and 1,000'), 5); // 3 14 and 1 000
      expect(countWords("'quoted'"), 1);
      expect(countWords('-dash'), 1);
    });

    test('Chinese and Japanese count per character', () {
      expect(countWords('你好世界'), 4);
      expect(countWords('こんにちは'), 5);
      expect(countWords('カタカナ'), 4);
      expect(countWords('Hello 世界 world'), 4);
      expect(countWords('東京tower'), 3);
    });

    test('Korean is space separated', () {
      expect(countWords('안녕하세요 세계'), 2);
    });

    test('Arabic and Urdu are space separated, with their own digits', () {
      expect(countWords('مرحبا بالعالم'), 2);
      expect(countWords('یہ ایک تجربہ ہے'), 4);
      expect(countWords('قیمت ۱۲۳ روپے'), 3);
      expect(countWords('عدد ١٢٣'), 2);
    });

    test('ZWNJ inside a word keeps it one word', () {
      expect(countWords('می‌خواهم'), 1);
      expect(countWords('a‌'), 1);
    });

    test('RTL text mixed with Latin', () {
      expect(countWords('TaskFlow ایپ is great'), 4);
    });

    test('combining marks stay with their base letter', () {
      expect(countWords('école'), 1);
      expect(countWords('कैसे हो'), 2);
    });

    test('emoji are not words', () {
      expect(countWords('hello 😀 world'), 2);
    });

    test('a note word count comes from the derived plain text', () {
      final doc = NoteDocument.parse(deltaFromPlainText('你好 world\nیہ ہے'));
      expect(doc.wordCount, 5);
    });
  });

  group('excerpt', () {
    test('short text is returned collapsed, with no ellipsis', () {
      expect(buildExcerpt('  a \n b\t c '), 'a b c');
      expect(buildExcerpt(''), '');
    });

    test('exact length is untouched', () {
      final s = 'x' * 20;
      expect(buildExcerpt(s, maxLength: 20), s);
    });

    test('long text is cut at a word boundary with an ellipsis', () {
      final out = buildExcerpt('alpha beta gamma delta epsilon', maxLength: 18);
      expect(out, 'alpha beta gamma…');
      expect(out.runes.length, lessThanOrEqualTo(18));
    });

    test('a single huge word is cut at the limit', () {
      final out = buildExcerpt('x' * 100, maxLength: 10);
      expect(out, '${'x' * 9}…');
    });

    test('never splits a surrogate pair', () {
      final out = buildExcerpt('😀' * 30, maxLength: 11);
      expect(out, '${'😀' * 10}…');
    });

    test('unspaced scripts are cut at the limit', () {
      final out = buildExcerpt('你好世界' * 10, maxLength: 9);
      expect(out, '${'你好世界你好世界'}…');
    });

    test('result never exceeds maxLength code points', () {
      for (var n = 2; n < 40; n++) {
        final out = buildExcerpt(
          'The quick brown fox jumps over it',
          maxLength: n,
        );
        expect(out.runes.length, lessThanOrEqualTo(n));
      }
    });

    test('rejects a silly limit', () {
      expect(() => buildExcerpt('x', maxLength: 1), throwsArgumentError);
    });

    test('document excerpt uses the plain text', () {
      final doc = NoteDocument.parse(
        delta([
          text('Title'),
          text('\n', {'header': 1}),
          text('body text\n'),
        ]),
      );
      expect(doc.excerpt(), 'Title body text');
    });
  });

  group('link extraction', () {
    test('link attributes, embeds and pasted addresses, in order, unique', () {
      final doc = NoteDocument.parse(
        delta([
          text('see '),
          text('that note', {'link': 'taskflow://note/n-1'}),
          text(' and '),
          {
            'insert': {'task': 't-9'},
          },
          text(' then taskflow://note/n-1 again, taskflow://task/t-2.\n'),
          text('web', {'link': 'https://example.com/a'}),
          text(' '),
          text('web', {'link': 'https://example.com/a'}),
          text(' '),
          text('mail', {'link': 'mailto:a@b.co'}),
          text(' '),
          text('ftp', {'link': 'ftp://nope'}),
          text('\n'),
        ]),
      );
      expect(doc.links.noteIds, ['n-1']);
      expect(doc.links.taskIds, ['t-9', 't-2']);
      expect(doc.links.urls, ['https://example.com/a', 'mailto:a@b.co']);
    });

    test('parseNoteAddress', () {
      expect(
        parseNoteAddress('taskflow://note/abc'),
        const NoteRef('note', 'abc'),
      );
      expect(
        parseNoteAddress('  TASKFLOW://Task/x_1?a=b '),
        const NoteRef('task', 'x_1'),
      );
      expect(
        parseNoteAddress('taskflow://note/abc#h'),
        const NoteRef('note', 'abc'),
      );
      expect(parseNoteAddress('taskflow://note/'), isNull);
      expect(parseNoteAddress('taskflow://folder/abc'), isNull);
      expect(parseNoteAddress('taskflow://note/a b'), isNull);
      expect(parseNoteAddress('https://x'), isNull);
    });

    test('a note with no links', () {
      expect(NoteDocument.parse(emptyDeltaBody).links.refs, isEmpty);
      expect(NoteLinks.empty.noteIds, isEmpty);
    });

    test('ids are case preserved, addresses case insensitive', () {
      final doc = NoteDocument.parse(delta([text('TASKFLOW://NOTE/AbC\n')]));
      expect(doc.links.refs.single, const NoteRef('note', 'AbC'));
      expect(const NoteRef('note', 'AbC').toString(), 'taskflow://note/AbC');
    });
  });
}
