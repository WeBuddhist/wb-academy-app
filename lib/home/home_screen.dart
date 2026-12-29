import 'package:material_ui/material_ui.dart';

import '../auth/auth_repository.dart';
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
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
    );
  }
}
