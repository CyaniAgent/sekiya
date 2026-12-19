import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/mapping.dart';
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
  Future<DocumentBody> _load() => context.read<Accounts>().document(widget.type);
  late Future<DocumentBody> _data = _load();
  void _retry() => setState(() => _data = _load());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(documentTitle(context, widget.type))),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: FutureBuilder<DocumentBody>(
            future: _data,
            builder: (context, result) {
              if (result.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (result.hasError) {
                return StatusPanel(
                  context.l10n.issue(errorText(result.error!)),
                  action: context.l10n.retry,
                  onTap: _retry,
                );
              }
              final document = result.requireData;
              final body = Markdown(
                data: document.markdown,
                imageBuilder: (uri, title, alt) => Text(alt ?? ''),
                selectable: true,
                padding: const EdgeInsets.all(20),
              );
              if (!document.fromDownloadCenter) return body;
              return Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(context.l10n.documentFromDownload),
                    trailing: TextButton(onPressed: _retry, child: Text(context.l10n.retry)),
                  ),
                  Expanded(child: body),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
