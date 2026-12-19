import 'package:flutter/material.dart';
import 'package:beyond_word/widgets/search_widget.dart';

class SearchScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Set the background color to white
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: SearchWidget(),
      ),
    );
  }
}
