import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../core/comes_back.dart';
import '../core/course.dart';
import '../core/learner_store.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/parts/tab_row.dart';
import '../core/server/answer_cubit.dart';
import '../core/server/server_client.dart';
import '../core/why_locked.dart';
import '../l10n/texts.dart';
import 'content_cubit.dart';
import 'content_tab.dart';
import 'course_cubit.dart';
import 'course_header.dart';
import 'course_repository.dart';
import 'course_standing.dart';
import 'course_tab.dart';
import 'home_tab.dart';
import 'late_completions.dart';
import 'subsection_screen.dart';

/// A course that the learner joined.
class CourseScreen extends StatefulWidget {
  const CourseScreen._(this.course, {required this.from, required this.goOnAt});

  /// Only someone who is signed in has courses. [from] is the name of the page
  /// before. The lesson with the block called [goOnAt] opens too, on top of this.
  static Route<void> route(
    Course course, {
    required String from,
    String? goOnAt,
  }) => MaterialPageRoute(
    builder: (_) => course.lockAt(DateTime.now()) == null
        ? MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (context) => CourseCubit(
                  CourseRepository(
                    context.read<ServerClient>(),
                    context.read<LearnerStore>().videoPlaces,
                    course,
                    username: (context.read<AuthCubit>().state as SignedIn)
                        .learner
                        .username,
                  ),
                  context.read<LateCompletions>(),
                )..open(),
              ),
              BlocProvider(create: (_) => ContentCubit()),
            ],
            child: CourseScreen._(course, from: from, goOnAt: goOnAt),
          )
        : _LockedCourseScreen(course, from: from),
  );

  final Course course;
  final String from;
  final String? goOnAt;

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  final _name = GlobalKey();
  final _tab = GlobalKey();
  var _open = CourseTab.home;

  // Stays while the learner looks at another tab.
  var _card = 0;

  /// What to open once the app knows where in the course it is. Null if there is
  /// nothing, or no longer.
  late String? _goOnAt = widget.goOnAt;

  void _goOn(BuildContext context, AnswerState<CourseStanding> state) {
    final id = _goOnAt;
    final place = id == null ? null : state.answer?.contents.whereIs(id);
    if (place == null) return;
    _goOnAt = null;
    // Not if the learner went somewhere else meanwhile.
    if (ModalRoute.of(context)!.isCurrent) {
      openPlace(context, place, from: widget.course.name);
    }
  }

  void _show(CourseTab tab) {
    _goOnAt = null;
    setState(() => _open = tab);
    // The one before can have been scrolled further. The new one begins at its
    // top, and the picture and the name of the course stay away.
    final before = _tab.currentContext!;
    final part = before.findRenderObject()!;
    final top = RenderAbstractViewport.of(part).getOffsetToReveal(part, 0);
    final page = Scrollable.of(before).position;
    if (page.pixels > top.offset) page.jumpTo(top.offset);
  }

  @override
  Widget build(BuildContext context) {
    final CourseScreen(:course, :from) = widget;
    final cubit = context.read<CourseCubit>();
    final texts = Texts.of(context);
    return BlocListener<CourseCubit, AnswerState<CourseStanding>>(
      listener: _goOn,
      child: ComesBack(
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
                tabs: {
                  for (final tab in CourseTab.values) tab: tab.face(texts),
                },
                open: _open,
                onOpen: _show,
                sides: sides,
              ),
            ),
            KeyedSubtree(
              key: _tab,
              child: switch (_open) {
                CourseTab.home => HomeTab(
                  course,
                  sides: sides,
                  card: _card,
                  onCard: (card) => _card = card,
                  onOpenTab: _show,
                  onOpenList: (list) {
                    context.read<ContentCubit>().choose(list);
                    _show(CourseTab.content);
                  },
                ),
                CourseTab.content => ContentTab(course, sides: sides),
                // In English only. All of them are built before a learner gets this
                // app, see the plan.
                _ => PagePart(
                  sides: sides,
                  top: 24,
                  child: const Text(
                    'Not built yet',
                    textAlign: TextAlign.center,
                  ),
                ),
              },
            ),
          ],
        ),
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
