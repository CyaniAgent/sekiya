# Repository Guidelines

## Project Structure

Sekiya is a Flutter client for OTTOhub and otoo.live on Android phones, tablets, and TV. The app starts in `lib/main.dart`. Put SDK adapters, accounts, and persistence in `lib/data/`, shared content models and format handling in `lib/domain/`, screens and navigation in `lib/ui/`, and playback and danmaku in `lib/player/`. The wordmark in `assets/` and app icon in `web/icons/` are declared in `pubspec.yaml`. Keep user-facing strings in the Chinese and English ARB files in `lib/l10n/`. Unit and widget tests live in `test/`, and device tests live in `integration_test/`.

## Build, Test, and Development

Use Flutter 3.50 or later and Dart 3.14.3 or later within the `pubspec.yaml` constraint. Use JDK 21 for Android builds. Run commands from the repository root.

- `flutter pub get` installs dependencies.
- `flutter run -d windows` starts a Windows debug session. Use `flutter run --flavor mobile` or `flutter run --flavor tv` on Android.
- `flutter analyze` runs static analysis. `flutter test` runs the unit and widget suite.
- `flutter gen-l10n` regenerates `lib/l10n/generated/` after ARB edits.
- `flutter build apk --release --flavor mobile` builds the signed mobile APK. Use `--flavor tv` for TV and set `SEKIYA_SIGNING_PROPERTIES` locally before release builds.

## Coding Style

Use UTF-8, LF, and two-space indentation. Use four spaces for Kotlin, Gradle Kotlin scripts, and XML. Name Dart files `lower_snake_case`, types `UpperCamelCase`, and members `lowerCamelCase`. Format changed Dart files with `dart format`. The formatter uses a 100-column width, and analysis uses `flutter_lints` with strict casts, inference, and raw types.

## Testing

Name tests `*_test.dart` and place them near related tests. Use `flutter_test` and reuse the fakes in `test/support.dart` for network and player interactions. For a focused run, use `flutter test test/ui/player_test.dart`. See the [README](README.md#开发) for the Windows danmaku integration command. The CI configuration runs format, analysis, and test checks without a numeric coverage gate.

## Commits and Pull Requests

Follow the recent history with short, action-oriented Chinese commit subjects. Include a task ID when applicable, as in `（PLAYER-002）`. In pull requests, summarize the behavior change, link related issues, and list verification commands and devices. Include screenshots for visible changes and identify the mobile or TV layout shown.
