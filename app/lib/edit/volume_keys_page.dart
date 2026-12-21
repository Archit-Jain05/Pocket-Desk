import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../layout.dart';
import '../look/look.dart';
import '../session.dart';

const _buttons = [('up', 'Volume up'), ('down', 'Volume down')];
const _gestures = [('click', 'Single click'), ('double', 'Double click'), ('triple', 'Triple click'), ('long', 'Long press')];

/// What each gesture on a volume button does. A page chosen here opens at once, and the same
/// gesture takes you back to where you were, until you swipe somewhere yourself.
class VolumeKeysPage extends StatefulWidget {
  const VolumeKeysPage({super.key, required this.store, required this.pages});
  final Store store;

  /// The deck's pages as they are being set up now.
  final List<DeckPage> pages;

  @override
  State<VolumeKeysPage> createState() => _VolumeKeysPageState();
}

class _VolumeKeysPageState extends State<VolumeKeysPage> {
  List<DeckPage> get _openable => [for (final p in widget.pages) if (!p.hidden && p.kind != PageKind.media) p];

  String _name(String action) => switch (action) {
        'none' => 'Nothing',
        'turn' => 'Turn the page',
        'left' => 'Page to the left',
        'right' => 'Page to the right',
        _ when action.startsWith('page:') => widget.pages.where((p) => 'page:${p.id}' == action).firstOrNull?.title ?? 'A page that is gone',
        _ => 'Nothing',
      };

  Future<void> _choose(String button, String gesture, String title) async {
    final now = widget.store.keyAction(button, gesture);
    final options = <(String, String, String?)>[
      ('none', 'Nothing', null),
      ('turn', 'Turn the page', 'The button nearer the left goes back, the other goes on'),
      ('left', 'Page to the left', null),
      ('right', 'Page to the right', null),
      for (final p in _openable) ('page:${p.id}', p.title, 'Opens it; the same gesture goes back'),
    ];
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final (id, name, note) in options)
            RadioListTile<String>(
              value: id,
              groupValue: now,
              title: Text(name),
              subtitle: note == null ? null : Text(note, style: const TextStyle(color: C.muted)),
              onChanged: (v) => Navigator.pop(context, v),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final key = '$button.$gesture';
    setState(() {
      // the usual (a click turns the page, the rest do nothing) isn't kept
      if (picked == (gesture == 'click' ? 'turn' : 'none')) {
        widget.store.volumeKeys.remove(key);
      } else {
        widget.store.volumeKeys[key] = picked;
      }
    });
    widget.store.save();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(backgroundColor: C.bg, title: const Text('Volume buttons')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              'Choose what each button does while PocketDesk is open. Open a page with a gesture, and the same gesture takes you back to the page you were on, unless you have swiped somewhere since.',
              style: t.bodyMedium!.copyWith(color: C.muted),
            ),
          ),
          for (final (button, buttonName) in _buttons) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(spacing: 8, children: [const Icon(LucideIcons.volume2, size: 18, color: C.accent), Text(buttonName, style: t.titleMedium)]),
            ),
            for (final (gesture, gestureName) in _gestures)
              ListTile(
                title: Text(gestureName),
                subtitle: Text(_name(widget.store.keyAction(button, gesture)), style: const TextStyle(color: C.muted)),
                trailing: const Icon(LucideIcons.chevronRight, color: C.muted),
                onTap: () => _choose(button, gesture, '$buttonName: ${gestureName.toLowerCase()}'),
              ),
          ],
        ],
      ),
    );
  }
}
