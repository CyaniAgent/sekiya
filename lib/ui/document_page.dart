import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../l10n/strings.dart';
import 'core.dart';

String documentTitle(BuildContext context, ServiceDocument type) => switch (type) {
  ServiceDocument.terms => context.l10n.serviceTerms,
  ServiceDocument.privacy => context.l10n.servicePrivacy,
  ServiceDocument.content => context.l10n.serviceRules,
};

class ContentRulesIcon extends StatelessWidget {
  const ContentRulesIcon({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.serviceRules,
    onPressed: () => openPage<void>(context, const DocumentPage(ServiceDocument.content)),
    icon: const Icon(Icons.policy_outlined, size: 20),
  );
}

class ContentRulesButton extends StatelessWidget {
  const ContentRulesButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => openPage<void>(context, const DocumentPage(ServiceDocument.content)),
    label: Text(context.l10n.serviceRules),
    icon: const Icon(Icons.policy_outlined, size: 18),
  );
}

class DocumentPage extends StatefulWidget {
  const DocumentPage(this.type, {super.key});
  final ServiceDocument type;
  @override
  State<DocumentPage> createState() => _DocumentPageState();
}

class _DocumentPageState extends State<DocumentPage> {
  Future<String> _load() => context.read<Accounts>().document(widget.type);
  late Future<String> _data = _load();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(documentTitle(context, widget.type))),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: FutureBuilder<String>(
            future: _data,
            builder: (context, result) {
              if (result.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (result.hasError) {
                return StatusPanel(
                  context.l10n.loadFailed,
                  action: context.l10n.retry,
                  onTap: () => setState(() => _data = _load()),
                );
              }
              return Markdown(
                data: result.requireData,
                imageBuilder: (uri, title, alt) => Text(alt ?? ''),
                selectable: true,
                padding: const EdgeInsets.all(20),
              );
            },
          ),
        ),
      ),
    ),
  );
}
