// ignore_for_file: use_super_parameters, use_build_context_synchronously, library_private_types_in_public_api

import 'dart:io';
import 'package:beyond_word/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:beyond_word/services/post_service.dart';

class CreatePost extends StatefulWidget {
  const CreatePost({Key? key}) : super(key: key);

  @override
  _CreatePostState createState() => _CreatePostState();
}

class _CreatePostState extends State<CreatePost> {
  final TextEditingController _postController = TextEditingController();
  File? _selectedMedia; // Holds the selected image or video
  bool _isSubmitting = false;

  Future<void> _pickMedia() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80, // Compress the image
    );

    if (pickedFile != null) {
      setState(() {
        _selectedMedia = File(pickedFile.path);
      });
    }
  }

  Future<String?> _uploadMedia(File file) async {
    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final storageRef =
          FirebaseStorage.instance.ref().child('post_media/$fileName');

      // Upload the file to Firebase Storage
      final uploadTask = await storageRef.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      return null;
    }
  }

  Future<void> _createPost() async {
    if (_postController.text.trim().isEmpty && _selectedMedia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Post content or media is required.")),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final String? currentUserId = getCurrentUserId();
      if (currentUserId == null) {
        throw Exception("User not logged in.");
      }

      String? mediaUrl;
      if (_selectedMedia != null) {
        mediaUrl = await _uploadMedia(_selectedMedia!);
      }

      await PostService().addPost(
        content: _postController.text.trim(),
        userId: currentUserId,
        mediaUrl: mediaUrl,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_selectedMedia != null
              ? "Post created and awaiting admin approval."
              : "Post created successfully!"),
        ),
      );
      Navigator.pop(context); // Go back to the previous screen
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating post: $e")),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Create Confession",
          textAlign: TextAlign.center,
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00928F),
      ),
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          // Content Container with fixed height
          Container(
            width: MediaQuery.of(context).size.width,
            height: 300,
            color: Colors.grey[200], // Background color for the container
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _postController,
              maxLines: null,
              decoration: InputDecoration(
                hintText: "What's in your heart?",
                filled: true,
                fillColor: Colors.grey[200], // Match container color
                border: const OutlineInputBorder(
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Bar with Post and Add Media Buttons
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey[200] ?? Colors.grey, // Stronger shadow
                  blurRadius: 10, // Increased blur
                  offset: const Offset(0, 4), // More noticeable position
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Add Media Button
                IconButton(
                  onPressed: _pickMedia,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: Color(0xFF00928F),
                  ),
                ),

                // Post Button
                _isSubmitting
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _createPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00928F),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 20),
                        ),
                        child: const Text(
                          "Post",
                          style: TextStyle(color: Colors.black, fontSize: 16),
                        ),
                      ),
              ],
            ),
          ),

          SizedBox(height: 4), // Add margin to ensure the shadow is visible

          // Media Container
          Expanded(
            child: Container(
              color: Colors.white, // Larger container background
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _selectedMedia != null
                      ? Container(
                          width: 150, // Square size
                          height: 150, // Square size
                          color: Colors.black, // Background color for preview
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              _selectedMedia!,
                              fit: BoxFit.contain, // Fit media inside square
                            ),
                          ),
                        )
                      : const SizedBox.shrink(), // Empty if no media selected
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
