import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../core/comes_back.dart';
import '../core/course.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/parts/tab_row.dart';
import '../core/server/server_client.dart';
import '../core/why_locked.dart';
import '../l10n/texts.dart';
import 'course_cubit.dart';
import 'course_header.dart';
import 'course_repository.dart';
import 'course_tab.dart';
import 'home_tab.dart';

/// A course that the learner joined.
class CourseScreen extends StatefulWidget {
  const CourseScreen._(this.course, {required this.from});

  /// Only someone who is signed in has courses. [from] is the name of the page
  /// before.
  static Route<void> route(Course course, {required String from}) =>
      MaterialPageRoute(
        builder: (_) => course.lockAt(DateTime.now()) == null
            ? BlocProvider(
                create: (context) => CourseCubit(
                  CourseRepository(
                    context.read<ServerClient>(),
                    course,
                    username: (context.read<AuthCubit>().state as SignedIn)
                        .learner
                        .username,
                  ),
                )..open(),
                child: CourseScreen._(course, from: from),
              )
            : _LockedCourseScreen(course, from: from),
      );

  final Course course;
  final String from;

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  final _name = GlobalKey();
  var _open = CourseTab.home;

  @override
  Widget build(BuildContext context) {
    final CourseScreen(:course, :from) = widget;
    final cubit = context.read<CourseCubit>();
    final texts = Texts.of(context);
    void open(CourseTab tab) => setState(() => _open = tab);
    return ComesBack(
      onComeBack: cubit.comeBack,
      child: NextPage(
        from: from,
        title: course.name,
        titleOnPage: _name,
        onRefresh: cubit.refresh,
        slivers: (sides) => [
          PagePart(
            sides: sides,
            bottom: 12,
            child: CourseHeader(course, nameKey: _name),
          ),
          PinnedHeaderSliver(
            child: TabRow(
              tabs: {for (final tab in CourseTab.values) tab: tab.face(texts)},
              open: _open,
              onOpen: open,
              sides: sides,
            ),
          ),
          switch (_open) {
            CourseTab.home => HomeTab(course, sides: sides, onOpenTab: open),
            // In English only. All of them are built before a learner gets this
            // app, see the plan.
            _ => PagePart(
              sides: sides,
              top: 24,
              child: const Text('Not built yet', textAlign: TextAlign.center),
            ),
          },
        ],
      ),
    );
  }
}

/// A course that the learner can't open, and why.
class _LockedCourseScreen extends StatelessWidget {
  const _LockedCourseScreen(this.course, {required this.from});

  final Course course;
  final String from;

  @override
  Widget build(BuildContext context) => NextPage(
    from: from,
    slivers: (sides) => [
      PagePart(sides: sides, child: CourseHeader(course)),
      if (course.lockAt(DateTime.now()) case final lock?)
        PagePart(sides: sides, top: 24, child: WhyLocked(lock)),
    ],
  );
}
