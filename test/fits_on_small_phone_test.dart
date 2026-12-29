import 'dart:ui';

import 'everything_fits.dart';

void main() => testEverythingFits(
  'a small phone with large text',
  const Size(320, 568),
  textScale: 2,
);
