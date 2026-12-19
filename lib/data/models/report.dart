import 'package:cloud_firestore/cloud_firestore.dart';

/// Why a post was reported. The ids are checked by the security rules.
enum ReportReason {
  selfHarm('self_harm', 'Self-harm or suicide'),
  hate('hate', 'Violence or hate'),
  attack('attack', 'Personal attack or bullying'),
  privacy('privacy', "Shares someone's private info"),
  spam('spam', 'Spam or scam'),
  other('other', 'Something else');

  const ReportReason(this.id, this.label);
  final String id;
  final String label;

  static ReportReason byId(String id) =>
      values.firstWhere((r) => r.id == id, orElse: () => other);
}

/// A user's report about a post. Only admins can read reports.
class Report {
  const Report({
    required this.id,
    required this.postId,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final ReportReason reason;
  final DateTime createdAt;

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Report(
      id: doc.id,
      postId: d['postId'] as String? ?? '',
      reason: ReportReason.byId(d['reason'] as String? ?? ''),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
