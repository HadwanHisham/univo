// ignore_for_file: use_super_parameters, library_private_types_in_public_api, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:beyond_word/widgets/report_widget.dart';
import 'package:beyond_word/services/post_service.dart';

class DotButton extends StatefulWidget {
  final String postId;

  const DotButton({Key? key, required this.postId}) : super(key: key);

  @override
  _DotButtonState createState() => _DotButtonState();
}

class _DotButtonState extends State<DotButton> {
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
  }

  Future<void> _checkIfSaved() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      final savedPosts = await PostService().fetchSavedPostIds(userId);
      setState(() {
        _isSaved = savedPosts.contains(widget.postId);
      });
    } catch (e) {
      // ignore: avoid_print
      print("Error checking saved status: $e");
    }
  }

  Future<void> _toggleSavePost() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You must be logged in to save posts.")),
      );
      return;
    }

    try {
      await PostService().toggleSavePost(widget.postId, userId);
      setState(() {
        _isSaved = !_isSaved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isSaved ? "Post saved!" : "Post unsaved!")),
      );
    } catch (e) {
      // ignore: avoid_print
      print("Error toggling save: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to toggle save. Try again.")),
      );
    }
  }

  void _openReportWidget(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ReportWidget(postId: widget.postId),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        if (value == 'report') {
          _openReportWidget(context);
        } else if (value == 'save') {
          _toggleSavePost();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              const Icon(Icons.flag, color: Colors.black),
              const SizedBox(width: 8),
              const Text("Report"),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'save',
          child: Row(
            children: [
              Image.asset(
                _isSaved ? 'assets/unbookmarked.png' : 'assets/bookmark.png',
                width: 24,
                height: 24,
              ),
              const SizedBox(width: 8),
              Text(_isSaved ? "Unsave" : "Save"),
            ],
          ),
        ),
      ],
    );
  }
}
