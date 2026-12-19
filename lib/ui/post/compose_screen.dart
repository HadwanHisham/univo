import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/places.dart';
import '../../core/post_image.dart';
import '../../core/topics.dart';
import '../../data/models/session.dart';
import '../../data/repositories/post_repository.dart';
import '../search/place_screen.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/states.dart';

/// Write a new post: pick a topic, write, optionally tag a kulliyyah or
/// mahallah, add a photo or a poll.
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.initialTopic, this.initialPlace});
  final String? initialTopic;
  final String? initialPlace;

  static Future<void> open(BuildContext context,
          {String? topic, String? place}) =>
      Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ComposeScreen(initialTopic: topic, initialPlace: place),
      ));

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  static const _maxLength = 1000;
  final _text = TextEditingController();
  static const _maxOptions = 4;
  static const _maxOptionLength = 80;
  late String? _topic = widget.initialTopic;
  late String? _place = widget.initialPlace;
  Uint8List? _photo;

  /// Poll option fields, or null when the post has no poll.
  List<TextEditingController>? _poll;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    for (final c in _poll ?? const <TextEditingController>[]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _options => [for (final c in _poll ?? []) c.text.trim()];

  /// A poll needs a question (the post text) and 2-4 different options.
  bool get _pollReady {
    if (_poll == null) return true;
    final options = _options;
    return _text.text.trim().isNotEmpty &&
        options.every((o) => o.isNotEmpty) &&
        options.map((o) => o.toLowerCase()).toSet().length == options.length;
  }

  bool get _canPost =>
      !_posting &&
      _topic != null &&
      (_text.text.trim().isNotEmpty || _photo != null) &&
      _pollReady;

  TextEditingController _optionField() =>
      TextEditingController()..addListener(() => setState(() {}));

  void _addPoll() => setState(() => _poll = [_optionField(), _optionField()]);

  void _removePoll() {
    final fields = _poll;
    setState(() => _poll = null);
    // Dispose after the fields have left the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in fields ?? const <TextEditingController>[]) {
        c.dispose();
      }
    });
  }

  void _removeOption(int i) {
    final field = _poll![i];
    setState(() => _poll!.removeAt(i));
    WidgetsBinding.instance.addPostFrameCallback((_) => field.dispose());
  }

  Future<void> _pickPlace() async {
    final place = await pickPlace(context, selected: _place);
    if (place != null && mounted) setState(() => _place = place.id);
  }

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
        place: _place,
        poll: _poll == null ? null : _options,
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

  Widget _pollEditor(ColorScheme scheme) {
    final fields = _poll!;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Poll · votes are anonymous',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: scheme.primary)),
              ),
              IconButton(
                tooltip: 'Remove poll',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: _removePoll,
              ),
            ],
          ),
          for (var i = 0; i < fields.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: fields[i],
                      maxLength: _maxOptionLength,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Option ${i + 1}',
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: fields.length > 2
                        ? IconButton(
                            tooltip: 'Remove option',
                            icon: const Icon(Icons.remove_circle_outline,
                                size: 20),
                            onPressed: () => _removeOption(i),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          if (fields.length < _maxOptions)
            TextButton.icon(
              onPressed: () => setState(() => fields.add(_optionField())),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add option'),
            ),
        ],
      ),
    );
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
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _place == null
                ? ActionChip(
                    avatar: const Icon(Icons.place_outlined, size: 18),
                    label: const Text('Add kulliyyah or mahallah'),
                    onPressed: _pickPlace,
                  )
                : InputChip(
                    avatar: Icon(Icons.place_rounded,
                        size: 18, color: scheme.secondary),
                    label: Text(Places.byId(_place)?.short ?? _place!),
                    onPressed: _pickPlace,
                    onDeleted: () => setState(() => _place = null),
                    deleteButtonTooltipMessage: 'Remove tag',
                  ),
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
              hintText: _poll != null
                  ? 'Ask your question…'
                  : topic?.hint ?? 'Pick a topic, then start writing…',
              filled: false,
              border: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          if (_poll != null) ...[
            _pollEditor(scheme),
            const SizedBox(height: 12),
          ],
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
            const SizedBox.shrink(),
          Wrap(
            spacing: 4,
            children: [
              if (_photo == null)
                TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Add photo'),
                ),
              if (_poll == null)
                TextButton.icon(
                  onPressed: _addPoll,
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: const Text('Add poll'),
                ),
            ],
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
