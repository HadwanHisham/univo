import 'package:flutter/material.dart';
import 'package:beyond_word/utils/post_image.dart';

class ViewFullImage extends StatelessWidget {
  final String mediaUrl; // The URL of the image to display

  const ViewFullImage({Key? key, required this.mediaUrl}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Background for better viewing experience
      body: Column(
        children: [
          // Top bar with close button
          Container(
            color: Colors.black, // Same background color as the screen
            padding: const EdgeInsets.only(
                top: 32, left: 16, right: 16), // Add padding for status bar
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context), // Close the view
                ),
                const Spacer(), // Optional, to center-align other content if needed
              ],
            ),
          ),

          // Media display
          Expanded(
            child: Center(
              child: PostImage(
                mediaUrl,
                fit: BoxFit.contain, // Ensure the image fits within the screen
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Text(
                      "Failed to load image",
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
