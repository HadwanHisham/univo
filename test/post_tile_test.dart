import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:univo/core/theme.dart';
import 'package:univo/data/models/post.dart';
import 'package:univo/data/models/session.dart';
import 'package:univo/ui/widgets/post_tile.dart';

Post _post({
  String authorId = 'other',
  String topic = 'ask',
  String status = PostStatus.approved,
  String? bestReplyId,
  List<String> likedBy = const [],
}) =>
    Post(
      id: 'p1',
      authorId: authorId,
      authorName: 'Brave Fox 42',
      topic: topic,
      text: 'Where can I print near KICT?',
      image: null,
      status: status,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      likedBy: likedBy,
      replyCount: 3,
      bestReplyId: bestReplyId,
    );

Future<void> _pump(WidgetTester tester, Post post, {bool dark = false}) {
  const session = Session(
    uid: 'me',
    nickname: 'Quiet Owl 27',
    isAdmin: false,
    savedPostIds: [],
  );
  return tester.pumpWidget(Provider<Session>.value(
    value: session,
    child: MaterialApp(
      theme: buildTheme(dark ? Brightness.dark : Brightness.light),
      home: Scaffold(body: PostTile(post: post)),
    ),
  ));
}

void main() {
  testWidgets('shows nickname, time, topic, text and counts', (tester) async {
    await _pump(tester, _post(likedBy: ['a', 'b']));
    expect(find.text('Brave Fox 42'), findsOneWidget);
    expect(find.text('  ·  2h'), findsOneWidget);
    expect(find.text('Q&A'), findsOneWidget);
    expect(find.text('Where can I print near KICT?'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // likes
    expect(find.text('3'), findsOneWidget); // answers
    expect(find.text('🦊'), findsOneWidget); // avatar from the nickname
  });

  testWidgets('answered question shows the Answered badge', (tester) async {
    await _pump(tester, _post(bestReplyId: 'r1'));
    expect(find.text('Answered'), findsOneWidget);
  });

  testWidgets('own post waiting for review says so', (tester) async {
    await _pump(tester, _post(authorId: 'me', status: PostStatus.pending));
    expect(find.text('  you'), findsOneWidget);
    expect(find.textContaining('Waiting for a moderator'), findsOneWidget);
  });

  testWidgets('renders in dark mode', (tester) async {
    await _pump(tester, _post(), dark: true);
    expect(find.text('Brave Fox 42'), findsOneWidget);
  });
}
