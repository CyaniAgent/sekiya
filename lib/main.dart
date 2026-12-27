import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:app_links/app_links.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/accounts.dart';
import 'data/error_log.dart';
import 'data/app_updates.dart';
import 'data/library.dart';
import 'data/follows.dart';
import 'data/preferences.dart';
import 'l10n/app_language.dart';
import 'l10n/generated/app_localizations.dart';
import 'player/playback.dart';
import 'player/system_playback.dart';
import 'player/pip_layer.dart';
import 'data/offline.dart';
import 'data/unread.dart';
import 'ui/shell.dart';
import 'ui/incoming_links.dart';
import 'ui/welcome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPreferences.getInstance();
  final log = ErrorLog.instance..initialize(store);
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    log.recordRuntime(details.exception, framework: true);
    previousFlutterError?.call(details);
  };
  final dispatcher = PlatformDispatcher.instance;
  final previousError = dispatcher.onError;
  dispatcher.onError = (error, stack) {
    log.recordRuntime(error, framework: false);
    return previousError?.call(error, stack) ?? false;
  };
  const tv = appFlavor == 'tv' || bool.fromEnvironment('SEKIYA_TV');
  runApp(
    Sekiya(
      store: store,
      client: newClient(),
      tv: tv,
      links: AppLinks().uriLinkStream,
      setup: await Preferences.beginSetup(store),
    ),
  );
}

class Sekiya extends StatelessWidget {
  const Sekiya({
    required this.store,
    required this.client,
    this.tv = false,
    this.restore = true,
    this.setup = false,
    this.platformPlayer = false,
    this.createDownloads,
    this.links,
    super.key,
  });
  final Stream<Uri>? links;
  final SharedPreferences store;
  final OttohubClient client;
  final bool tv, restore, platformPlayer, setup;
  final Downloads Function(String owner)? createDownloads;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => Preferences(store, tv: tv)),
      Provider(create: (_) => AppUpdates(), dispose: (_, updates) => updates.cancel()),
      ChangeNotifierProvider(
        create: (context) {
          final accounts = Accounts(client);
          if (restore) {
            unawaited(accounts.restore(autoLive: context.read<Preferences>().on(Option.autoLive)));
          }
          return accounts;
        },
      ),
      ChangeNotifierProxyProvider2<Accounts, Preferences, Unread>(
        create: (_) => Unread(client),
        update: (_, accounts, prefs, unread) => unread!
          ..bind(
            accounts.signedIn ? accounts.sessionVersion : null,
            polling: prefs.value(Choice.messageBadge) != 0 && !prefs.on(Option.privateMode),
          ),
        lazy: false,
      ),
      ProxyProvider2<Accounts, Preferences, Library>(
        create: (_) => Library(client),
        update: (_, auth, prefs, previous) =>
            previous!..setSession(auth.sessionVersion, private: prefs.on(Option.privateMode)),
        dispose: (_, _) => client.close(),
        lazy: false,
      ),
    ],
    child: MultiProvider(
      providers: [
        // Switch private data without replacing the Navigator and its pending routes.
        ListenableProxyProvider<Accounts, Follows>(
          update: (context, auth, old) => old != null && old.owner == auth.owner
              ? old
              : Follows(auth.owner, context.read<Library>()),
          dispose: (_, follows) => follows.dispose(),
        ),
        Provider(create: (_) => SessionDrafts()),
        ListenableProxyProvider<Accounts, Shelf>(
          update: (context, auth, old) {
            final drafts = context.read<SessionDrafts>();
            drafts.retain(
              main: {auth.owner, for (final account in auth.savedAccounts) account.uid},
              live: {
                ?auth.profile(Site.live)?.uid,
                for (final account in auth.savedLiveAccounts) account.uid,
              },
            );
            if (old != null && old.owner == auth.owner) return old;
            return Shelf(store, auth.owner, drafts: drafts.main(auth.owner));
          },
          dispose: (_, shelf) => shelf.dispose(),
        ),
        ListenableProxyProvider<Accounts, Downloads>(
          update: (_, auth, old) => old != null && old.owner == auth.owner
              ? old
              : ((createDownloads?.call(auth.owner) ?? Downloads(store, auth.owner))..init()),
          dispose: (_, files) => files.dispose(),
          lazy: false,
        ),
        ChangeNotifierProxyProvider2<Shelf, Downloads, Playback>(
          create: (ctx) => Playback(
            ctx.read<Library>(),
            ctx.read<Shelf>(),
            ctx.read<Preferences>(),
            ctx.read<Downloads>(),
            platformPlayer: platformPlayer,
          ),
          update: (_, shelf, files, player) => player!..bindAccount(shelf, files),
        ),
        ChangeNotifierProvider(create: (ctx) => SystemPlayback(ctx.read<Playback>()), lazy: false),
        Provider(create: (ctx) => WatchStack(ctx.read<SystemPlayback>())),
      ],
      child: _Application(links, setup),
    ),
  );
}

class _Application extends StatefulWidget {
  const _Application(this.links, this.setup);
  final bool setup;
  final Stream<Uri>? links;
  @override
  State<_Application> createState() => _ApplicationState();
}

class _ApplicationState extends State<_Application> {
  late bool _setup = widget.setup;
  late final _incoming = IncomingLinks(widget.links, paused: _setup);

  @override
  void dispose() {
    _incoming.dispose();
    super.dispose();
  }

  ThemeData _theme(Preferences settings, Brightness brightness, ColorScheme? system) {
    final dark = brightness == Brightness.dark;
    final scheme = settings.on(Option.dynamicColor) && system != null
        ? system
        : ColorScheme.fromSeed(
            seedColor: settings.seed,
            brightness: brightness,
            dynamicSchemeVariant: settings.on(Option.expressiveColors)
                ? DynamicSchemeVariant.expressive
                : DynamicSchemeVariant.tonalSpot,
          );
    final bg = dark && settings.on(Option.black) ? Colors.black : scheme.surface;
    const variant = StyleVariant.material3Expressive;
    return ThemeData(
      colorScheme: scheme.copyWith(surface: bg),
      fontFamily: settings.font,
      scaffoldBackgroundColor: bg,
      // A cached route snapshot can retain the thumbnail while the live Hero is in flight.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          ...const PageTransitionsTheme().builders,
          // The default Android builder also previews back gestures; select an
          // explicit non-interactive transition when this option is disabled.
          TargetPlatform.android: !settings.on(Option.predictiveBack)
              ? const FadeForwardsPageTransitionsBuilder()
              : settings.value(Choice.predictiveBackStyle) == 1
              ? const PredictiveBackFullscreenPageTransitionsBuilder()
              : PredictiveBackPageTransitionsBuilder(
                  allowSnapshotting: settings.value(Choice.motionStyle) != 0,
                ),
        },
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: bg,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: const FilledButtonThemeData(variant: variant),
      outlinedButtonTheme: const OutlinedButtonThemeData(variant: variant),
      iconButtonTheme: const IconButtonThemeData(variant: variant),
      textButtonTheme: const TextButtonThemeData(variant: variant),
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 600)),
      focusColor: scheme.primary.withValues(alpha: settings.tv ? 0.34 : 0.14),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        elevation: 0,
      ),
      tabBarTheme: const TabBarThemeData(dividerHeight: 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.select<Preferences, Record>(
      (p) => (
        p.seed,
        p.theme,
        p.value(Choice.language),
        p.wordingRevision,
        p.font,
        p.on(Option.black),
        p.on(Option.dynamicColor),
        p.on(Option.expressiveColors),
        p.value(Choice.motionStyle),
        p.on(Option.predictiveBack),
        p.value(Choice.predictiveBackStyle),
        p.value(Choice.imageMemoryMb),
        p.value(Choice.tvInset),
      ),
    );
    final prefs = context.read<Preferences>();
    final imageCache = PaintingBinding.instance.imageCache;
    final imageCacheBytes = prefs.value(Choice.imageMemoryMb) * 1024 * 1024;
    if (imageCache.maximumSizeBytes != imageCacheBytes) {
      imageCache.maximumSizeBytes = imageCacheBytes;
    }
    final language = AppLanguage.values[prefs.value(Choice.language)];
    return DynamicColorBuilder(
      builder: (light, dark) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: prefs.tv ? 'Sekiya TV' : 'Sekiya',
        locale: language.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: language.delegates(prefs.standardWords),
        theme: _theme(prefs, Brightness.light, light),
        darkTheme: _theme(prefs, Brightness.dark, dark),
        themeMode: prefs.tv && prefs.theme == ThemeMode.system ? ThemeMode.dark : prefs.theme,
        builder: (context, child) {
          var media = MediaQuery.of(context);
          final inset = prefs.tv ? prefs.value(Choice.tvInset) / 100 : 0.0;
          if (inset > 0) {
            // Give SafeArea-aware controls a TV safe zone. Video still fills the screen.
            final x = (media.size.width * inset).roundToDouble();
            final y = (media.size.height * inset).roundToDouble();
            EdgeInsets safe(EdgeInsets system) => EdgeInsets.fromLTRB(
              system.left.clamp(x, double.infinity),
              system.top.clamp(y, double.infinity),
              system.right.clamp(x, double.infinity),
              system.bottom.clamp(y, double.infinity),
            );
            media = media.copyWith(
              padding: safe(media.padding),
              viewPadding: safe(media.viewPadding),
            );
          }
          if (prefs.value(Choice.motionStyle) == 2) {
            media = media.copyWith(disableAnimations: true);
          }
          return MediaQuery(
            data: media,
            child: PipLayer(child: child!),
          );
        },
        navigatorObservers: [_incoming],
        home: _setup
            ? WelcomePage(
                onFinish: () {
                  setState(() => _setup = false);
                  _incoming.resume();
                },
              )
            : const Shell(),
      ),
    );
  }
}
