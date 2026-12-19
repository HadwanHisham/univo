import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/session.dart';
import '../moderation/moderation_screen.dart';
import '../post/compose_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';
import '../widgets/line_icons.dart';
import '../widgets/motion.dart';
import 'feed_screen.dart';

/// Bottom navigation: Home, Search, New post, Profile, and Moderation for admins.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<Session, bool>((s) => s.isAdmin);
    final pages = <Widget>[
      const FeedScreen(),
      const SearchScreen(),
      const ProfileScreen(),
      if (isAdmin) const ModerationScreen(),
    ];
    final page = _page.clamp(0, pages.length - 1);

    // The "New post" button sits in the middle but opens a screen, not a tab.
    const composeIndex = 2;
    final selectedIndex = page >= composeIndex ? page + 1 : page;

    return Scaffold(
      body: IndexedStack(index: page, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) {
          if (i == composeIndex) {
            ComposeScreen.open(context);
          } else {
            setState(() => _page = i > composeIndex ? i - 1 : i);
          }
        },
        destinations: [
          _tab(LineGlyph.home, 'Home', selectedIndex == 0),
          _tab(LineGlyph.search, 'Search', selectedIndex == 1),
          _tab(LineGlyph.compose, 'New post', false),
          _tab(LineGlyph.person, 'Profile', selectedIndex == 3),
          if (isAdmin) _tab(LineGlyph.shield, 'Moderation', selectedIndex == 4),
        ],
      ),
    );
  }

  /// One icon for both states: it pops and morphs from outline to filled.
  static NavigationDestination _tab(
          LineGlyph glyph, String label, bool selected) =>
      NavigationDestination(
        icon: PopOnActivate(
          active: selected,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.8, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: LineIcon(glyph,
                key: ValueKey(selected), size: 25, filled: selected),
          ),
        ),
        label: label,
      );
}
