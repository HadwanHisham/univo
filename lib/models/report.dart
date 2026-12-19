import 'package:cloud_firestore/cloud_firestore.dart';

class Report {
  final String id;
  final String postId;
  final String reason;
  final DateTime timestamp;
  final String status;

  Report({
    required this.id,
    required this.postId,
    required this.reason,
    required this.timestamp,
    this.status = "Pending",
  });

  // Convert a Report object into a Firestore document
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'postId': postId,
      'reason': reason,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
    };
  }

  // Create a Report object from a Firestore document
  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'] ?? '',
      postId: map['postId'] ?? '',
      reason: map['reason'] ?? '',
      timestamp: map['timestamp'] is Timestamp
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.parse(map['timestamp']),
      status: map['status'] ?? 'Pending',
    );
  }
}
