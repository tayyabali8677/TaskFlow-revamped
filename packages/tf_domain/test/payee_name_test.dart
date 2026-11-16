import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('PayeeName', () {
    test('case, whitespace and edge punctuation are noise', () {
      expect(PayeeName.key('Careem'), PayeeName.key('  careem. '));
      expect(PayeeName.key('Cafe  Latte'), PayeeName.key('cafe latte'));
      expect(PayeeName.key('Careem -'), PayeeName.key('CAREEM'));
      expect(PayeeName.tidy('  Cafe \t Latte,'), 'Cafe Latte');
    });

    test('invisible direction marks from a paste are dropped', () {
      expect(PayeeName.key('\u200Fکریم\u200E'), PayeeName.key('کریم'));
      expect(PayeeName.tidy('\u202Bکریم\u202C'), 'کریم');
    });

    test('Arabic and Urdu spellings of the same word meet', () {
      // Arabic kaf and yeh against the Urdu letters.
      expect(PayeeName.key('كريم'), PayeeName.key('کریم'));
      // A tatweel and a short-vowel mark are decoration.
      expect(PayeeName.key('كَـريم'), PayeeName.key('کریم'));
    });

    test('numerals in other scripts equal ASCII ones', () {
      expect(PayeeName.key('باص ٥'), PayeeName.key('باص 5'));
      expect(PayeeName.key('بس ۱۲'), PayeeName.key('بس 12'));
    });

    test('Latin vowel accents fold, the Spanish n with a tilde does not', () {
      expect(PayeeName.key('Café'), PayeeName.key('cafe'));
      expect(PayeeName.key('Panadería'), PayeeName.key('panaderia'));
      expect(PayeeName.key('Año'), isNot(PayeeName.key('Ano')));
    });

    test('different payees stay different', () {
      expect(PayeeName.key('Bus 5'), isNot(PayeeName.key('Bus 50')));
      expect(PayeeName.key('Careem'), isNot(PayeeName.key('Careem Food')));
    });

    test('nothing left means no payee', () {
      expect(PayeeName.tidy(null), '');
      expect(PayeeName.tidy(' .- '), '');
      expect(PayeeName.key('\u200B'), '');
    });
  });

  group('topDescriptions reads descriptions as payees', () {
    LedgerEntry entry(String id, int minor, String note) => LedgerEntry(
          id: id,
          amount: Money(minor, Currency.pkr),
          type: EntryType.expense,
          accountId: 'a',
          date: LocalDate(2026, 3, 10),
          description: note,
        );

    test('spelling variants add up under one tidy name', () {
      final top = FinanceAnalytics.topDescriptions(
        [
          entry('1', 100, 'Careem.'),
          entry('2', 50, ' careem'),
          entry('3', 30, 'CAREEM\u200B'),
          entry('4', 90, 'كريم'),
          entry('5', 40, 'کریم '),
          entry('6', 20, '.'),
        ],
        currency: Currency.pkr,
        from: LocalDate(2026, 3, 1),
        to: LocalDate(2026, 3, 31),
      );
      // The alphabetically first tidied spelling is the one shown.
      expect(top.map((t) => t.description), ['CAREEM', 'كريم']);
      expect(top.first.total, const Money(180, Currency.pkr));
      expect(top.first.count, 3);
      expect(top.last.total, const Money(130, Currency.pkr));
      expect(top.last.count, 2);
    });
  });
}
