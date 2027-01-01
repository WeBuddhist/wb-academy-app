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
  done(Icons.check_circle, CupertinoIcons.checkmark_circle_fill),
  chosen(Icons.check, CupertinoIcons.checkmark_alt),
  choices(Icons.arrow_drop_down, CupertinoIcons.chevron_up_chevron_down),
  leadsOn(Icons.chevron_right, CupertinoIcons.right_chevron),
  back(Icons.arrow_back, CupertinoIcons.back),
  more(Icons.expand_more, CupertinoIcons.chevron_down),
  less(Icons.expand_less, CupertinoIcons.chevron_up),
  show(Icons.visibility_outlined, CupertinoIcons.eye),
  hide(Icons.visibility_off_outlined, CupertinoIcons.eye_slash),
  problem(Icons.error_outline, CupertinoIcons.exclamationmark_circle),
  offline(Icons.cloud_off_outlined, CupertinoIcons.wifi_slash),
  late(Icons.warning_amber, CupertinoIcons.exclamationmark_triangle),
  assignment(Icons.assignment_outlined, CupertinoIcons.doc_text),
  goOn(Icons.play_arrow_rounded, CupertinoIcons.play_fill),
  pause(Icons.pause_rounded, CupertinoIcons.pause_fill),
  tenBack(Icons.replay_10, CupertinoIcons.gobackward_10),
  tenOn(Icons.forward_10, CupertinoIcons.goforward_10),
  speed(Icons.speed, CupertinoIcons.speedometer),
  fullScreen(Icons.fullscreen, CupertinoIcons.arrow_up_left_arrow_down_right),
  leaveFullScreen(
    Icons.fullscreen_exit,
    CupertinoIcons.arrow_down_right_arrow_up_left,
  ),
  locked(Icons.lock_outline, CupertinoIcons.lock_fill),
  previous(Icons.chevron_left, CupertinoIcons.left_chevron),
  subsection(Icons.menu_book_outlined, CupertinoIcons.book),
  text(Icons.notes, CupertinoIcons.text_alignleft),
  video(Icons.play_circle_outline, CupertinoIcons.play_circle),
  home(Icons.home_outlined, CupertinoIcons.house),
  content(Icons.format_list_bulleted, CupertinoIcons.list_bullet),
  progress(Icons.donut_large, CupertinoIcons.chart_pie),
  dates(Icons.calendar_today_outlined, CupertinoIcons.calendar),
  downloads(Icons.download_outlined, CupertinoIcons.arrow_down_circle),
  discussions(Icons.forum_outlined, CupertinoIcons.chat_bubble_2),
  other(Icons.more_horiz, CupertinoIcons.ellipsis);

  const AppIcon(this.material, this.cupertino);

  final IconData material;
  final IconData cupertino;

  /// The one for this phone.
  IconData of(BuildContext context) =>
      usesCupertino(context) ? cupertino : material;
}
