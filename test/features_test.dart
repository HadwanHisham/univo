import 'package:flutter_test/flutter_test.dart';
import 'package:univo/core/places.dart';
import 'package:univo/data/models/activity.dart';
import 'package:univo/data/models/post.dart';
import 'package:univo/data/models/reply.dart';
import 'package:univo/data/repositories/post_repository.dart';

Reply _reply(String id, {String? parent, String? to, int minute = 0}) => Reply(
      id: id,
      authorId: 'u_$id',
      authorName: 'Brave Fox 42',
      text: 'reply $id',
      createdAt: DateTime(2026, 12, 19, 10, minute),
      parentId: parent,
      replyToId: to ?? parent,
      replyToName: parent == null ? null : 'Kind Panda 18',
    );

Post _post(String id,
        {int likes = 0, int replies = 0, int hoursAgo = 1, List<int>? votes}) =>
    Post(
      id: id,
      authorId: 'a',
      authorName: 'Kind Panda 18',
      topic: 'news',
      text: 'post $id',
      image: null,
      status: PostStatus.approved,
      createdAt: DateTime.now().subtract(Duration(hours: hoursAgo)),
      likedBy: [for (var i = 0; i < likes; i++) 'u$i'],
      replyCount: replies,
      bestReplyId: null,
      poll: votes == null ? null : [for (final _ in votes) 'option'],
      pollVotes: votes ?? const [],
    );

void main() {
  group('reply threads', () {
    test('replies to replies hang under their top-level reply', () {
      final threads = buildThreads([
        _reply('r1', minute: 1),
        _reply('r2', minute: 2),
        _reply('r3', parent: 'r1', minute: 3),
        _reply('r4', parent: 'r1', to: 'r3', minute: 4),
      ]);
      expect(threads.map((t) => t.reply.id), ['r1', 'r2']);
      expect(threads.first.children.map((r) => r.id), ['r3', 'r4']);
      expect(threads.last.children, isEmpty);
    });

    test('the best answer is pinned first, with its replies', () {
      final threads = buildThreads([
        _reply('r1', minute: 1),
        _reply('r2', minute: 2),
        _reply('r3', parent: 'r2', minute: 3),
      ], bestReplyId: 'r2');
      expect(threads.map((t) => t.reply.id), ['r2', 'r1']);
      expect(threads.first.children.single.id, 'r3');
    });

    test('a reply whose parent was deleted still shows', () {
      final threads = buildThreads([_reply('r3', parent: 'gone')]);
      expect(threads.single.reply.id, 'r3');
    });

    test('replying to a reply goes into the same thread', () {
      expect(_reply('r1').threadId, 'r1');
      expect(_reply('r3', parent: 'r1').threadId, 'r1');
    });
  });

  group('hot this week', () {
    test('replies weigh more than likes, newest breaks ties', () {
      final posts = sortHot([
        _post('quiet', likes: 1),
        _post('liked', likes: 5),
        _post('talked', likes: 1, replies: 3), // 1 + 6 = 7
        _post('old_tie', likes: 5, hoursAgo: 30),
      ]);
      expect(posts.map((p) => p.id), ['talked', 'liked', 'old_tie', 'quiet']);
    });

    test('poll votes count half', () {
      expect(_post('p', likes: 2, votes: [3, 1]).hotScore, 4);
    });
  });

  group('polls', () {
    test('totals add up every option', () {
      final post = _post('p', votes: [12, 5, 2]);
      expect(post.hasPoll, isTrue);
      expect(post.totalVotes, 19);
      expect(_post('q').hasPoll, isFalse);
    });
  });

  group('places', () {
    test('ids are unique and found by id', () {
      final ids = Places.all.map((p) => p.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(Places.byId('kict')?.short, 'KICT');
      expect(Places.byId('m_ali')?.isMahallah, isTrue);
      expect(Places.byId(null), isNull);
      expect(Places.byId('somewhere_new'), isNull);
    });
  });

  group('activity', () {
    ActivityItem like(int count) => ActivityItem(
          id: 'l_p',
          type: ActivityType.like,
          postId: 'p',
          actorName: 'Kind Panda 18',
          snippet: '',
          count: count,
          read: false,
          createdAt: DateTime.now(),
        );

    test('like lines count the others', () {
      expect(like(1).action, 'liked your post');
      expect(like(2).action, 'and 1 other liked your post');
      expect(like(5).action, 'and 4 others liked your post');
    });

    test('snippets are one short line', () {
      expect(snippetOf('  hello \n  campus  '), 'hello campus');
      final long = snippetOf('a' * 300);
      expect(long.length, 120);
      expect(long.endsWith('…'), isTrue);
    });
  });
}
