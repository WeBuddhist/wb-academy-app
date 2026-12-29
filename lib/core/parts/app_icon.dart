import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// The icons that look different on an iPhone and on Android.
enum AppIcon {
  learn(Icons.school_outlined, CupertinoIcons.book),
  learnOpen(Icons.school, CupertinoIcons.book_fill),
  profile(Icons.person_outlined, CupertinoIcons.person),
  profileOpen(Icons.person, CupertinoIcons.person_fill),
  language(Icons.language, CupertinoIcons.globe),
  theme(Icons.contrast, CupertinoIcons.circle_lefthalf_fill),
  about(Icons.info_outline, CupertinoIcons.info_circle),
  logOut(Icons.logout, CupertinoIcons.square_arrow_right),
  chosen(Icons.check, CupertinoIcons.checkmark_alt),
  leadsOn(Icons.chevron_right, CupertinoIcons.right_chevron);

  const AppIcon(this.material, this.cupertino);

  final IconData material;
  final IconData cupertino;

  /// The one for this phone.
  IconData of(BuildContext context) =>
      usesCupertino(context) ? cupertino : material;
}
