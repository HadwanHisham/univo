import 'package:flutter/material.dart';

import '../../core/places.dart';
import '../../core/topics.dart';
import '../../data/repositories/post_repository.dart';
import '../activity/activity_screen.dart';
import '../search/place_screen.dart';
import '../widgets/post_list.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';

/// Home: every approved post, filterable by topic and by kulliyyah or
/// mahallah; sorted by latest, hot this week, or most liked. Pull down to refresh. The bell (top right)
/// opens your Activity.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String? _topic;
  String? _place;
  FeedSort _sort = FeedSort.latest;

  Future<void> _choosePlace() async {
    final picked = await pickPlace(
      context,
      selected: _place,
      title: 'Show posts from',
      message: 'Only posts tagged with this kulliyyah or mahallah.',
    );
    if (picked != null && mounted) setState(() => _place = picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final topic = _topic == null ? null : Topics.byId(_topic!);
    final place = Places.byId(_place);
    final where = [
      if (topic != null) topic.label,
      if (place != null) place.short,
    ].join(' · ');
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const UnivoWordmark(size: 26),
        actions: const [ActivityBell(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          _TopicBar(
            selected: _topic,
            onSelected: (id) => setState(() => _topic = id),
          ),
          _FilterBar(
            sort: _sort,
            place: place,
            onSort: (sort) => setState(() => _sort = sort),
            onPickPlace: _choosePlace,
            onClearPlace: () => setState(() => _place = null),
          ),
          const Divider(),
          Expanded(
            // A new key per filter starts a fresh live query.
            child: PostStreamList(
              key: ValueKey((_topic, _place, _sort)),
              load: () => PostRepository.instance
                  .feed(topic: _topic, place: _place, sort: _sort),
              empty: EmptyState(
                icon: _sort == FeedSort.hot
                    ? Icons.local_fire_department_outlined
                    : Icons.forum_outlined,
                title: _sort == FeedSort.hot
                    ? 'Nothing${where.isEmpty ? '' : ' in $where'} this week yet'
                    : where.isEmpty
                        ? 'Nothing here yet'
                        : 'No posts in $where yet',
                message: place == null
                    ? 'Be the first to post. Tap + below.'
                    : 'Be the first: tap + and add ${place.short} to your post.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _sortIcon(FeedSort sort) => switch (sort) {
      FeedSort.latest => Icons.schedule_rounded,
      FeedSort.hot => Icons.local_fire_department_outlined,
      FeedSort.top => Icons.favorite_border_rounded,
    };

/// Under the topics: one-tap sort pills on the left, and a kulliyyah or
/// mahallah filter on the right.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.sort,
    required this.place,
    required this.onSort,
    required this.onPickPlace,
    required this.onClearPlace,
  });

  final FeedSort sort;
  final Place? place;
  final ValueChanged<FeedSort> onSort;
  final VoidCallback onPickPlace;
  final VoidCallback onClearPlace;

  static String _short(FeedSort sort) => switch (sort) {
        FeedSort.latest => 'Latest',
        FeedSort.hot => 'Hot',
        FeedSort.top => 'Most liked',
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final option in FeedSort.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _Pill(
                        icon: _sortIcon(option),
                        label: _short(option),
                        tooltip: option.label,
                        selected: option == sort,
                        onTap: () => onSort(option),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: scheme.outlineVariant,
          ),
          _Pill(
            icon: place == null ? Icons.place_outlined : Icons.place_rounded,
            label: place?.short ?? 'Place',
            tooltip: place == null
                ? 'Filter by kulliyyah or mahallah'
                : 'Showing ${place!.short} only',
            selected: place != null,
            onTap: onPickPlace,
            trailing: place == null
                ? Icon(Icons.expand_more_rounded,
                    size: 18, color: scheme.onSurfaceVariant)
                : InkResponse(
                    onTap: onClearPlace,
                    radius: 16,
                    child: Icon(Icons.close_rounded,
                        size: 17, color: scheme.onPrimaryContainer),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A small rounded toggle: filled when on, plain text when off.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color =
        selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? scheme.primaryContainer : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 34,
              padding:
                  EdgeInsets.only(left: 10, right: trailing == null ? 12 : 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: color),
                  const SizedBox(width: 5),
                  Text(label,
                      style: TextStyle(
                          color: color,
                          fontSize: 13.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500)),
                  if (trailing != null) ...[
                    const SizedBox(width: 2),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopicBar extends StatelessWidget {
  const _TopicBar({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _chip(context, null, 'All', Icons.auto_awesome_outlined),
          for (final t in Topics.all) _chip(context, t.id, t.label, t.icon),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String? id, String label, IconData icon) {
    final isSelected = selected == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(id),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
