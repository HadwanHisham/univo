import 'package:flutter/material.dart';

import '../../core/nickname.dart';
import '../../core/theme.dart';

/// Round avatar showing the animal from a random nickname ("Quiet Owl 27" → 🦉).
class NicknameAvatar extends StatelessWidget {
  const NicknameAvatar(this.nickname, {super.key, this.size = 40});

  final String nickname;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: avatarColor(Nickname.colorSeed(nickname), brightness),
      ),
      child: Text(
        Nickname.emojiFor(nickname),
        style: TextStyle(fontSize: size * 0.52, height: 1),
      ),
    );
  }
}
