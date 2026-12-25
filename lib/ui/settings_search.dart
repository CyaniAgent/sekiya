part of 'settings.dart';

class _FindSetting extends StatefulWidget {
  const _FindSetting();
  @override
  State<_FindSetting> createState() => _FindSettingState();
}

class _FindSettingState extends State<_FindSetting> {
  final _field = TextEditingController();
  String _query = '';
  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _select(String text) {
    _field.text = text;
    FocusScope.of(context).unfocus();
    setState(() => _query = text.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final tv = context.watch<Preferences>().tv;
    final l = context.l10n;
    final results = [
      if (_query.isNotEmpty)
        for (final section in _Section.values) ..._controls(context, section, query: _query),
      if (_query.isNotEmpty &&
          [
            l.about,
            l.appVersion,
            l.licenses,
            if (AppUpdates.supported) ...[l.checkUpdates, l.autoCheckUpdates, 'GitHub'],
          ].any((label) => label.toLowerCase().contains(_query)))
        ListTile(
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(l.about),
          subtitle: Text(l.aboutDetails),
          onTap: context.touchAction(() => openPage<void>(context, const AboutSekiya())),
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        toolbarHeight: 64 + (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 40),
        title: TextField(
          controller: _field,
          autofocus: !tv,
          decoration: InputDecoration(
            hintText: context.l10n.searchSettings,
            border: InputBorder.none,
            suffixIcon: _field.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.l10n.clearSearch,
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => _select(''),
                  ),
          ),
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              key: ValueKey(_query),
              padding: const EdgeInsets.only(bottom: 40),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (_query.isEmpty || results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _query.isEmpty ? context.l10n.commonSettings : context.l10n.noSettings,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final word in [
                              if (tv) context.l10n.remote,
                              context.l10n.language,
                              context.l10n.openDestination,
                              context.l10n.profileShortcuts,
                              context.l10n.navigationOrder,
                              if (context.read<Preferences>().on(Option.fullscreenActions))
                                context.l10n.fullscreenShortcuts,
                              context.l10n.motionKeyword,
                              context.l10n.radiusKeyword,
                              context.l10n.channels,
                              context.l10n.themeColor,
                              if (!tv) context.l10n.miniKeyword,
                              context.l10n.danmaku,
                              context.l10n.speedKeyword,
                              context.l10n.privateKeyword,
                              context.l10n.inbox,
                              context.l10n.preview,
                              if (!tv) ...[
                                context.l10n.barKeyword,
                                context.l10n.scrolling,
                                context.l10n.fullscreen,
                              ],
                            ])
                              ActionChip(
                                autofocus: tv && word == context.l10n.remote,
                                label: Text(word),
                                onPressed: () => _select(word),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ...results,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
