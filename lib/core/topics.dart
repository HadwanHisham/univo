import 'package:flutter/material.dart';

/// A post topic. The [id] is what is stored in Firestore (and checked by the
/// security rules), so ids must never change once in use.
class Topic {
  const Topic(this.id, this.label, this.icon, this.hint);

  final String id;
  final String label;
  final IconData icon;

  /// Placeholder text shown in the composer for this topic.
  final String hint;

  bool get isQuestion => id == Topics.askId;
}

abstract final class Topics {
  static const askId = 'ask';

  static const all = <Topic>[
    Topic('confession', 'Confession', Icons.lock_outline_rounded,
        "Say what you can't say out loud…"),
    Topic(askId, 'Q&A', Icons.help_outline_rounded, 'Ask the campus anything…'),
    Topic('news', 'Campus news', Icons.campaign_outlined,
        "What's happening on campus?"),
    Topic('life', 'Cats & life', Icons.pets_outlined,
        'Share a moment: a cat, a view, a thought…'),
    Topic('lost', 'Lost & found', Icons.travel_explore_rounded,
        'What did you lose or find, and where?'),
    Topic('events', 'Events', Icons.event_outlined, 'What, where and when?'),
    Topic('food', 'Food', Icons.restaurant_outlined, 'Where is good to eat?'),
  ];

  static Topic byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}
