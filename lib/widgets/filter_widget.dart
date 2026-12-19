import 'package:flutter/material.dart';

class FilterButton extends StatelessWidget {
  final String currentFilter; // Current filter option
  final ValueChanged<String>
      onFilterChanged; // Callback to notify parent about filter change

  const FilterButton({
    Key? key,
    required this.currentFilter,
    required this.onFilterChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        onFilterChanged(value); // Notify parent about filter change
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'likes',
          child: Text('Sort by Likes'),
        ),
        const PopupMenuItem(
          value: 'date',
          child: Text('Sort by Date'),
        ),
      ],
      icon: const Icon(Icons.filter_list), // Icon for the filter button
    );
  }
}
