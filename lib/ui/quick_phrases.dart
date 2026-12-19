import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../l10n/strings.dart';

List<String> defaultPhrases(BuildContext context) => [
  context.l10n.phraseHero,
  context.l10n.phraseLove,
  context.l10n.phraseNice,
  context.l10n.phraseNutrition,
];

class QuickPhraseRow extends StatelessWidget {
  const QuickPhraseRow({required this.phrases, required this.onInsert, super.key});

  final List<String> phrases;
  final ValueChanged<String>? onInsert;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final phrase in phrases)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(phrase),
              onPressed: onInsert == null ? null : () => onInsert!(phrase),
            ),
          ),
      ],
    ),
  );
}

Future<void> editPhrases(BuildContext context) async {
  final shelf = context.read<Shelf>();
  final result = await showDialog<List<String>>(
    context: context,
    builder: (context) => _PhraseEditor(initial: shelf.phrases),
  );
  if (result != null && context.mounted && context.read<Shelf>() == shelf) {
    shelf.setPhrases(result);
  }
}

class _PhraseEditor extends StatefulWidget {
  const _PhraseEditor({required this.initial});
  final List<String> initial;
  @override
  State<_PhraseEditor> createState() => _PhraseEditorState();
}

class _PhraseEditorState extends State<_PhraseEditor> {
  late final _input = TextEditingController(text: widget.initial.join('\n'));
  bool _invalid = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _save() {
    final items = _input.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toSet()
        .toList();
    if (!Shelf.validPhrases(items)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, items);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l.editPhrases),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.customPhraseHint),
            const SizedBox(height: 16),
            TextField(
              controller: _input,
              autofocus: !context.read<Preferences>().tv,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
              decoration: InputDecoration(
                hintText: defaultPhrases(context).join('\n'),
                hintMaxLines: 4,
                errorText: _invalid ? l.invalidPhrases : null,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
