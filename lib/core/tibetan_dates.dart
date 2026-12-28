import 'package:intl/date_symbol_data_custom.dart';
import 'package:intl/date_symbols.dart';
import 'package:intl/number_symbols_data.dart';

/// Teaches Dart the Tibetan names of months and days, which it doesn't have.
/// Without this, dates are in English when the app is in Tibetan.
///
/// The names and the order of a date come from Unicode's language data (CLDR),
/// which iPhones use too. Numbers are written as in English, as they are there.
void addTibetanDates() {
  initializeDateFormattingCustom(
    locale: 'bo',
    symbols: _symbols,
    patterns: _patterns,
  );
  numberFormatSymbols['bo'] = numberFormatSymbols['en']!;
}

const _months = [
  'ཟླ་བ་དང་པོ',
  'ཟླ་བ་གཉིས་པ',
  'ཟླ་བ་གསུམ་པ',
  'ཟླ་བ་བཞི་པ',
  'ཟླ་བ་ལྔ་པ',
  'ཟླ་བ་དྲུག་པ',
  'ཟླ་བ་བདུན་པ',
  'ཟླ་བ་བརྒྱད་པ',
  'ཟླ་བ་དགུ་པ',
  'ཟླ་བ་བཅུ་པ',
  'ཟླ་བ་བཅུ་གཅིག་པ',
  'ཟླ་བ་བཅུ་གཉིས་པ',
];
const _shortMonths = [
  'ཟླ་༡',
  'ཟླ་༢',
  'ཟླ་༣',
  'ཟླ་༤',
  'ཟླ་༥',
  'ཟླ་༦',
  'ཟླ་༧',
  'ཟླ་༨',
  'ཟླ་༩',
  'ཟླ་༡༠',
  'ཟླ་༡༡',
  'ཟླ་༡༢',
];
const _narrowMonths = [
  '1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', //
];
// Sunday first.
const _days = [
  'གཟའ་ཉི་མ་',
  'གཟའ་ཟླ་བ་',
  'གཟའ་མིག་དམར་',
  'གཟའ་ལྷག་པ་',
  'གཟའ་ཕུར་བུ་',
  'གཟའ་པ་སངས་',
  'གཟའ་སྤེན་པ་',
];
const _shortDays = [
  'ཉི་མ་',
  'ཟླ་བ་',
  'མིག་དམར་',
  'ལྷག་པ་',
  'ཕུར་བུ་',
  'པ་སངས་',
  'སྤེན་པ་',
];
const _narrowDays = ['ཉི', 'ཟླ', 'མིག', 'ལྷག', 'ཕུར', 'སངས', 'སྤེན'];
const _eras = ['སྤྱི་ལོ་སྔོན་', 'སྤྱི་ལོ་'];
const _quarters = [
  'དུས་ཚིགས་དང་པོ།',
  'དུས་ཚིགས་གཉིས་པ།',
  'དུས་ཚིགས་གསུམ་པ།',
  'དུས་ཚིགས་བཞི་པ།',
];

final _symbols = DateSymbols(
  NAME: 'bo',
  ERAS: _eras,
  ERANAMES: _eras,
  NARROWMONTHS: _narrowMonths,
  STANDALONENARROWMONTHS: _narrowMonths,
  MONTHS: _months,
  STANDALONEMONTHS: [for (final month in _months) '$month་'],
  SHORTMONTHS: _shortMonths,
  STANDALONESHORTMONTHS: _shortMonths,
  WEEKDAYS: _days,
  STANDALONEWEEKDAYS: _days,
  SHORTWEEKDAYS: _shortDays,
  STANDALONESHORTWEEKDAYS: _shortDays,
  NARROWWEEKDAYS: _narrowDays,
  STANDALONENARROWWEEKDAYS: _narrowDays,
  SHORTQUARTERS: _quarters,
  QUARTERS: _quarters,
  AMPMS: ['སྔ་དྲོ་', 'ཕྱི་དྲོ་'],
  DATEFORMATS: [
    'y MMMMའི་ཚེས་d, EEEE',
    'སྤྱི་ལོ་y MMMMའི་ཚེས་d',
    'y ལོའི་MMMཚེས་d',
    'y-MM-dd',
  ],
  TIMEFORMATS: ['HH:mm:ss zzzz', 'HH:mm:ss z', 'HH:mm:ss', 'HH:mm'],
  DATETIMEFORMATS: ['{1} {0}', '{1} {0}', '{1} {0}', '{1} {0}'],
  // Counted from Monday, so 6 is Sunday.
  FIRSTDAYOFWEEK: 6,
  WEEKENDRANGE: [5, 6],
  FIRSTWEEKCUTOFFDAY: 5,
);

const _patterns = {
  'd': 'd',
  'E': 'ccc',
  'EEEE': 'cccc',
  'LLL': 'LLL',
  'LLLL': 'LLLL',
  'M': 'L',
  'Md': 'MM-dd',
  'MEd': 'MM-dd, EEE',
  'MMM': 'LLL',
  'MMMd': 'MMMཚེས་d',
  'MMMEd': 'MMMཚེས་d, EEE',
  'MMMM': 'LLLL',
  'MMMMd': 'MMMMའི་ཚེས་d',
  'MMMMEEEEd': 'MMMMའི་ཚེས་d, EEEE',
  'QQQ': 'QQQ',
  'QQQQ': 'QQQQ',
  'y': 'y',
  'yM': 'y-MM',
  'yMd': 'y-MM-dd',
  'yMEd': 'y-MM-dd, EEE',
  'yMMM': 'y LLL',
  'yMMMd': 'y ལོའི་MMMཚེས་d',
  'yMMMEd': 'y MMM d, EEE',
  'yMMMM': 'y MMMM',
  'yMMMMd': 'སྤྱི་ལོ་y MMMMའི་ཚེས་d',
  'yMMMMEEEEd': 'y MMMMའི་ཚེས་d, EEEE',
  'yQQQ': 'y QQQ',
  'yQQQQ': 'y QQQQ',
  'H': 'HH',
  'Hm': 'HH:mm',
  'Hms': 'HH:mm:ss',
  'j': 'HH',
  'jm': 'HH:mm',
  'jms': 'HH:mm:ss',
  'jmv': 'HH:mm v',
  'jmz': 'HH:mm z',
  'jz': 'HH z',
  'm': 'm',
  'ms': 'mm:ss',
  's': 's',
  'v': 'v',
  'z': 'z',
  'zzzz': 'zzzz',
  'ZZZZ': 'ZZZZ',
};
