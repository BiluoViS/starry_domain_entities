<p align="center">
  <img src=".github/assets/starry-logo.png" alt="Starry logo" width="120" height="120">
</p>
<h1 align="center">Starry Domain Entities</h1>
<p align="center"><strong>English</strong> · <a href="README.zh-CN.md">简体中文</a></p>

Dart data models for Starry characters, worldbooks, presets, Skills, collections, and media references. Dart and Flutter apps can share the same models and JSON formats.

`AppMediaSource` distinguishes content, server references, external URLs, bundled assets and local inputs. `MediaAssetAddress` distinguishes current asset slots from immutable published revision files. Storage, execution and access checks remain with the caller.

Skills carry standalone and hosted loading paths, conditional references, and binding load modes. Hosts supply trusted unlocked conditions; the same selection governs prompt text and tool-visible files.

Character drafts and overview projections retain group-only greetings independently of alternate greetings.

Worldbook entries preserve eligibility, scoped projection identities and budget priority. Bindings may pin a revision and content digest; hosts must reject changed content until the author explicitly selects a new revision.

## Quick start

Use Dart 3.9.2 or later. Clone this repository and run `dart pub get`. Dependencies use fixed Git commits recorded in `pubspec.yaml`.

Add this package as a Git dependency pinned to a published commit in your Dart project, then import its public library:

```dart
import 'package:starry_domain_entities/starry_domain_entities.dart';
```

For local development, clone the dependencies alongside this repository, copy [`pubspec_overrides.yaml.example`](pubspec_overrides.yaml.example) to `pubspec_overrides.yaml`, and run `dart pub get`. The override file is ignored by Git.

When publishing dependency changes, publish compiler → entities in order and set the compiler dependency's Git ref to its published commit.

## License

[Apache 2.0](LICENSE)
