import 'package:flutter/material.dart';

import '../../core/places.dart';
import '../../data/repositories/post_repository.dart';
import '../post/compose_screen.dart';
import '../widgets/post_list.dart';
import '../widgets/states.dart';

/// Every post tagged with one kulliyyah or mahallah, e.g. all of KICT.
class PlaceScreen extends StatefulWidget {
  const PlaceScreen({super.key, required this.place});
  final Place place;

  static Future<void> open(BuildContext context, Place place) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => PlaceScreen(place: place)));

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(place.short),
            if (!place.isMahallah)
              Text(place.name,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ComposeScreen.open(context, place: place.id),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Post here'),
      ),
      body: PostStreamList(
        load: () => PostRepository.instance.feed(place: widget.place.id),
        empty: EmptyState(
          icon: Icons.place_outlined,
          title: 'Nothing tagged ${place.short} yet',
          message: 'When you post, tap "Add kulliyyah or mahallah" to tag it.',
        ),
      ),
    );
  }
}

/// Bottom sheet to pick a kulliyyah or mahallah. Returns the chosen place.
Future<Place?> pickPlace(
  BuildContext context, {
  String? selected,
  String title = 'Tag a place',
  String message =
      'Optional. Helps people find posts about their kulliyyah or mahallah.',
}) =>
    showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(message),
            PlaceChips(
              selected: selected,
              onSelected: (place) => Navigator.pop(context, place),
            ),
          ],
        ),
      ),
    );

/// The kulliyyahs, then the mahallahs, as tappable chips.
class PlaceChips extends StatelessWidget {
  const PlaceChips({super.key, required this.onSelected, this.selected});

  final ValueChanged<Place> onSelected;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    Widget section(String title, List<Place> places) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in places)
                  ChoiceChip(
                    label: Text(p.isMahallah
                        ? p.short.replaceFirst('Mahallah ', '')
                        : p.short),
                    tooltip: p.isMahallah ? p.short : p.name,
                    selected: selected == p.id,
                    onSelected: (_) => onSelected(p),
                  ),
              ],
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        section('Kulliyyah', Places.kulliyyahs),
        section('Mahallah', Places.mahallahs),
      ],
    );
  }
}
