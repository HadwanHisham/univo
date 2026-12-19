import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:univo/core/nickname.dart';
import 'package:univo/core/time_ago.dart';
import 'package:univo/core/topics.dart';
import 'package:univo/data/models/post.dart';

void main() {
  group('Nickname', () {
    // Must match validNickname() in firestore.rules.
    final rulesPattern = RegExp(r'^[A-Z][a-z]+ [A-Z][a-z]+ [1-9][0-9]$');

    test('random nicknames always pass the security rules format', () {
      final rng = Random(1);
      for (var i = 0; i < 2000; i++) {
        final name = Nickname.random(rng);
        expect(rulesPattern.hasMatch(name), isTrue, reason: name);
        final parts = name.split(' ');
        expect(Nickname.adjectives, contains(parts[0]));
        expect(Nickname.animals.keys, contains(parts[1]));
      }
    });

    test('every word fits the rules pattern', () {
      for (final w in [...Nickname.adjectives, ...Nickname.animals.keys]) {
        expect(RegExp(r'^[A-Z][a-z]+$').hasMatch(w), isTrue, reason: w);
      }
    });

    test('avatar emoji and colour come from the nickname', () {
      expect(Nickname.emojiFor('Quiet Owl 27'), '🦉');
      expect(Nickname.emojiFor('weird'), '🙂');
      expect(Nickname.colorSeed('Quiet Owl 27'),
          Nickname.colorSeed('Quiet Owl 27'));
    });
  });

  group('Post.keywordsFor', () {
    test('lower-cases, splits on punctuation, removes duplicates', () {
      expect(Post.keywordsFor("Where's the BEST nasi lemak? Best, best!"),
          ['wheres', 'the', 'best', 'nasi', 'lemak']);
    });

    test('drops one-letter words and keeps numbers', () {
      expect(
          Post.keywordsFor('a cat at block E3'), ['cat', 'at', 'block', 'e3']);
    });

    test('keeps Malay and other letters', () {
      expect(Post.keywordsFor('Kucing comel di Mahallah'),
          ['kucing', 'comel', 'di', 'mahallah']);
    });

    test('is capped at 60 words (the rules limit)', () {
      final text = List.generate(100, (i) => 'word$i').join(' ');
      expect(Post.keywordsFor(text), hasLength(60));
    });
  });

  group('timeAgo', () {
    final now = DateTime(2026, 12, 19, 12);

    test('short relative times', () {
      expect(
          timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'now');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5m');
      expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), '3h');
      expect(timeAgo(now.subtract(const Duration(days: 2)), now: now), '2d');
    });

    test('dates after a week', () {
      expect(timeAgo(DateTime(2026, 12, 1), now: now), '1 Dec');
      expect(timeAgo(DateTime(2025, 3, 9), now: now), '9 Mar 2025');
    });
  });

  test('topic ids match the security rules', () {
    expect(Topics.all.map((t) => t.id), [
      'confession',
      'ask',
      'news',
      'life',
      'lost',
      'events',
      'food',
    ]);
    expect(Topics.byId(Topics.askId).isQuestion, isTrue);
  });
}
