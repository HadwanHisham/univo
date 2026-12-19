import 'package:flutter/material.dart';
import 'package:beyond_word/models/post.dart';
import 'package:beyond_word/models/report.dart';
import 'package:beyond_word/services/post_service.dart';
import 'package:beyond_word/utils/post_image.dart';

class AdminReportScreen extends StatefulWidget {
  const AdminReportScreen({Key? key}) : super(key: key);

  @override
  _AdminReportScreenState createState() => _AdminReportScreenState();
}

class _AdminReportScreenState extends State<AdminReportScreen> {
  final PostService _postService = PostService();

  Future<void> _handleAction(String postId, String reportId) async {
    try {
      await _postService.blurPost(postId); // Blur the post
      await _postService.updateReportStatus(
          reportId, "solved"); // Update report status
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Post marked as handled.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to handle post: $e")),
      );
    }
  }

  Future<void> _handlePardon(String reportId) async {
    try {
      await _postService.deleteReport(reportId); // Delete the report
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Report pardoned successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to pardon report: $e")),
      );
    }
  }

  Future<void> _deletePostAndReport(String postId, String reportId) async {
    try {
      await _postService.deletePost(postId); // Delete the post
      await _postService.deleteReport(reportId); // Delete the report
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Post and report deleted successfully.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to delete post or report: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            "Admin Reports",
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color.fromARGB(255, 15, 15, 15),
          centerTitle: true,
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFFdea510),
            tabs: const [
              Tab(
                child: Text(
                  "Pending",
                  style: TextStyle(color: Colors.orange),
                ),
              ),
              Tab(
                child: Text(
                  "Solved",
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.white, // Change scaffold background to white
        body: TabBarView(
          children: [
            // Pending Section
            StreamBuilder<List<Report>>(
              stream: _postService.fetchReportsByStatus("pending"),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final reports = snapshot.data ?? [];
                if (reports.isEmpty) {
                  return const Center(child: Text("No pending reports."));
                }

                return ListView.builder(
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return FutureBuilder<Post?>(
                      future: _postService.fetchPostByIdOnce(report.postId, ""),
                      builder: (context, postSnapshot) {
                        if (postSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (!postSnapshot.hasData) {
                          return ListTile(
                            title: Text("Post ID: ${report.postId}"),
                            subtitle: Text("Reason: ${report.reason}"),
                          );
                        }

                        final post = postSnapshot.data!;
                        return Card(
                          margin: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    "Posted by: ${post.userId}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(post.content),
                              ),
                              if (post.mediaUrl != null &&
                                  post.mediaUrl!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: PostImage(
                                    post.mediaUrl!,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Text("Failed to load media."),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  "Reason: ${report.reason}",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  ElevatedButton(
                                    onPressed: () =>
                                        _handleAction(post.id, report.id),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                    ),
                                    child: const Text(
                                      "Action",
                                      style: TextStyle(color: Colors.black),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  ElevatedButton(
                                    onPressed: () => _handlePardon(report.id),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                    ),
                                    child: const Text(
                                      "Pardon",
                                      style: TextStyle(color: Colors.black),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
            // Solved Section
            StreamBuilder<List<Report>>(
              stream: _postService.fetchReportsByStatus("solved"),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final reports = snapshot.data ?? [];
                if (reports.isEmpty) {
                  return const Center(child: Text("No solved reports."));
                }

                return ListView.builder(
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return FutureBuilder<Post?>(
                      future: _postService.fetchPostByIdOnce(report.postId, ""),
                      builder: (context, postSnapshot) {
                        if (postSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (!postSnapshot.hasData) {
                          return ListTile(
                            title: Text("Post ID: ${report.postId}"),
                            subtitle: Text("Reason: ${report.reason}"),
                          );
                        }

                        final post = postSnapshot.data!;
                        return Card(
                          margin: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  "Reason: ${report.reason}",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              ListTile(
                                title: Text(post.content),
                                subtitle: Text("Posted by: ${post.userId}"),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  onPressed: () =>
                                      _deletePostAndReport(post.id, report.id),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
