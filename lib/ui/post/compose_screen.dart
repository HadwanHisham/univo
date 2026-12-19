import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/post_image.dart';
import '../../core/topics.dart';
import '../../data/models/session.dart';
import '../../data/repositories/post_repository.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/states.dart';

/// Write a new post: pick a topic, write, optionally add a photo.
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.initialTopic});
  final String? initialTopic;

  static Future<void> open(BuildContext context, {String? topic}) =>
      Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ComposeScreen(initialTopic: topic),
      ));

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  static const _maxLength = 1000;
  final _text = TextEditingController();
  late String? _topic = widget.initialTopic;
  Uint8List? _photo;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _canPost =>
      !_posting &&
      _topic != null &&
      (_text.text.trim().isNotEmpty || _photo != null);

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: PostImages.maxSide,
      maxHeight: PostImages.maxSide,
      imageQuality: PostImages.quality,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    if (bytes.length > PostImages.maxBytes) {
      showSnack(context, 'This photo is too large. Please choose another one.');
      return;
    }
    setState(() => _photo = bytes);
  }

  Future<void> _post() async {
    if (!_canPost) return;
    final session = context.read<Session>();
    setState(() => _posting = true);
    final hasPhoto = _photo != null;
    final ok = await runGuarded(
      context,
      () => PostRepository.instance.create(
        authorId: session.uid,
        authorName: session.nickname,
        topic: _topic!,
        text: _text.text.trim(),
        image: hasPhoto ? PostImages.toDataUri(_photo!) : null,
      ),
      failure: "Couldn't post. Please try again.",
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _posting = false);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text(hasPhoto
          ? 'Posted. A moderator will check your photo before it appears.'
          : 'Posted.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final scheme = Theme.of(context).colorScheme;
    final topic = _topic == null ? null : Topics.byId(_topic!);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('New post'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(72, 38),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: _canPost ? _post : null,
              child: _posting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Post'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              NicknameAvatar(session.nickname, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.nickname,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Posting anonymously',
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('Topic', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in Topics.all)
                ChoiceChip(
                  avatar: Icon(t.icon, size: 16),
                  label: Text(t.label),
                  selected: _topic == t.id,
                  onSelected: (_) => setState(() => _topic = t.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 4,
            maxLines: null,
            maxLength: _maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17, height: 1.4),
            decoration: InputDecoration(
              hintText: topic?.hint ?? 'Pick a topic, then start writing…',
              filled: false,
              border: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          if (_photo != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(_photo!,
                      height: 260, width: double.infinity, fit: BoxFit.cover),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    tooltip: 'Remove photo',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _photo = null),
                  ),
                ),
              ],
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.image_outlined),
                label: const Text('Add photo'),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined,
                  size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Others only see your nickname. Posts with a photo are '
                  'checked by a moderator before they appear. Be kind, '
                  "and don't share anyone's private info.",
                  style:
                      TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
