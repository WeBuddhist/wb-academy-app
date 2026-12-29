import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../auth/auth_repository.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/page_tabs.dart';
import '../l10n/texts.dart';
import '../learn/learn_screen.dart';
import '../profile/profile_screen.dart';

/// What someone who is signed in sees first: a page, and the tabs that lead to
/// the others. Discover joins them in step 4 of the plan.
class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.learner, super.key});

  final Learner learner;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  /// Goes to [tab] or, if it is open already, back to the top of its page.
  void _open(int tab) {
    if (tab != _tab) return setState(() => _tab = tab);
    // Shared by all pages. The others are then at the top as well.
    final pages = PrimaryScrollController.of(context);
    if (!pages.hasClients) return;
    if (prefersStillness(context)) return pages.jumpTo(0);
    unawaited(pages.animateTo(0, duration: gentle, curve: Curves.easeOutCubic));
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Scaffold(
      // Only an iPhone's tab bar lets the page show through, and a page there
      // leaves room for it.
      extendBody: true,
      // Keeps each page as it was left.
      body: IndexedStack(
        index: _tab,
        children: [
          const LearnScreen(),
          ProfileScreen(learner: widget.learner),
        ],
      ),
      bottomNavigationBar: PageTabs(
        open: _tab,
        onOpen: _open,
        tabs: [
          PageTab(
            label: texts.coreMainscreenLearn,
            icon: AppIcon.learn,
            openIcon: AppIcon.learnOpen,
          ),
          PageTab(
            label: texts.coreMainscreenProfile,
            icon: AppIcon.profile,
            openIcon: AppIcon.profileOpen,
          ),
        ],
      ),
    );
  }
}
