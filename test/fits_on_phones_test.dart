import 'dart:ui';

import 'everything_fits.dart';

void main() => testEverythingFits({
  'a small phone with large text': (const Size(320, 568), 2.0),
  'a small phone held sideways': (const Size(568, 320), 1.0),
});
