import 'dart:ui';

import 'everything_fits.dart';

void main() => testEverythingFits(
  'a tablet with large text',
  const Size(1024, 768),
  textScale: 2,
);
