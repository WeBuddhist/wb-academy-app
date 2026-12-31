import 'package:flutter_bloc/flutter_bloc.dart';

import 'content_list.dart';
import 'contents.dart';

/// What the learner chose to see on the Content tab.
class ContentChoices {
  const ContentChoices({
    this.list = ContentList.all,
    this.openOrClosed = const {},
    this.withCompleted = const {ContentList.all},
  });

  final ContentList list;

  /// The sections that the learner opened or closed, by id, and whether each is
  /// open now. The others are open until they are completed.
  final Map<String, bool> openOrClosed;

  /// The lists that show what is completed. On the first one that is closed, and
  /// so not in the way.
  final Set<ContentList> withCompleted;

  /// Whether the open [list] shows what is completed.
  bool get showsCompleted => withCompleted.contains(list);
}

/// Keeps what the learner chose on the Content tab until they leave the course.
class ContentCubit extends Cubit<ContentChoices> {
  ContentCubit() : super(const ContentChoices());

  void choose(ContentList list) => _emit(list: list);

  void open(Section section, {required bool isOpen}) =>
      _emit(openOrClosed: {...state.openOrClosed, section.id: isOpen});

  /// Shows or hides what is completed on the open list.
  void showCompleted({required bool shows}) => _emit(
    withCompleted: {
      ...state.withCompleted.where((it) => it != state.list),
      if (shows) state.list,
    },
  );

  void _emit({
    ContentList? list,
    Map<String, bool>? openOrClosed,
    Set<ContentList>? withCompleted,
  }) => emit(
    ContentChoices(
      list: list ?? state.list,
      openOrClosed: openOrClosed ?? state.openOrClosed,
      withCompleted: withCompleted ?? state.withCompleted,
    ),
  );
}
