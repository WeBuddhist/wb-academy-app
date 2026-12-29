import 'dart:ui';

import 'everything_fits.dart';

void main() => testEverythingFits({
  'a tablet': (const Size(1024, 768), 1.0),
  'a tablet with large text': (const Size(1024, 768), 2.0),
});
