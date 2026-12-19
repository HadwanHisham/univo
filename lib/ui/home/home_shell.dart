import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/session.dart';
import '../moderation/moderation_screen.dart';
import '../post/compose_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';
import '../widgets/line_icons.dart';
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
          _tab(LineGlyph.home, 'Home'),
          _tab(LineGlyph.search, 'Search'),
          _tab(LineGlyph.compose, 'New post'),
          _tab(LineGlyph.person, 'Profile'),
          if (isAdmin) _tab(LineGlyph.shield, 'Moderation'),
        ],
      ),
    );
  }

  static NavigationDestination _tab(LineGlyph glyph, String label) =>
      NavigationDestination(
        icon: LineIcon(glyph, size: 25),
        selectedIcon: LineIcon(glyph, size: 25, filled: true),
        label: label,
      );
}
