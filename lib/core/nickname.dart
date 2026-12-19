import 'dart:math';

/// Every account gets one random nickname, e.g. "Quiet Owl 27".
/// Other students only ever see this nickname, never an email or real name.
///
/// The word lists are also checked by the Firestore security rules, so a
/// nickname can't be made up (e.g. "Official Admin 01"). Keep both in sync.
abstract final class Nickname {
  static const adjectives = <String>[
    'Quiet',
    'Brave',
    'Sleepy',
    'Curious',
    'Gentle',
    'Witty',
    'Calm',
    'Lucky',
    'Sunny',
    'Clever',
    'Cosy',
    'Swift',
    'Kind',
    'Bold',
    'Shy',
    'Merry',
  ];

  static const animals = <String, String>{
    'Owl': '🦉',
    'Cat': '🐱',
    'Fox': '🦊',
    'Panda': '🐼',
    'Tiger': '🐯',
    'Koala': '🐨',
    'Penguin': '🐧',
    'Rabbit': '🐰',
    'Turtle': '🐢',
    'Bear': '🐻',
    'Deer': '🦌',
    'Dolphin': '🐬',
    'Hedgehog': '🦔',
    'Otter': '🦦',
    'Sloth': '🦥',
    'Parrot': '🦜',
  };

  static String random([Random? rng]) {
    final r = rng ?? Random.secure();
    final adjective = adjectives[r.nextInt(adjectives.length)];
    final animal = animals.keys.elementAt(r.nextInt(animals.length));
    final number = 10 + r.nextInt(90); // always two digits
    return '$adjective $animal $number';
  }

  /// The animal emoji used as the avatar for [nickname].
  static String emojiFor(String nickname) {
    final parts = nickname.split(' ');
    return parts.length > 1 ? animals[parts[1]] ?? '🙂' : '🙂';
  }

  /// A stable number derived from [nickname], used to pick the avatar colour.
  static int colorSeed(String nickname) =>
      nickname.codeUnits.fold(0, (h, c) => (h * 31 + c) & 0x7fffffff);
}
