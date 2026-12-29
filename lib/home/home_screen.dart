import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../auth/auth_repository.dart';
import '../core/motion.dart';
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
      // Keeps each page as it was left.
      body: IndexedStack(
        index: _tab,
        children: [
          const LearnScreen(),
          ProfileScreen(learner: widget.learner),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _open,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.school_outlined),
              selectedIcon: const Icon(Icons.school),
              label: texts.coreMainscreenLearn,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outlined),
              selectedIcon: const Icon(Icons.person),
              label: texts.coreMainscreenProfile,
            ),
          ],
        ),
      ),
    );
  }
}
