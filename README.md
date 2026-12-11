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

Use Dart 3.9.2 or later. Clone this repository and run `dart pub get`.
This package has no runtime package dependencies.

Add this package as a Git dependency pinned to a published commit in your Dart project, then import its public library:

```dart
import 'package:starry_domain_entities/starry_domain_entities.dart';
```

Character, worldbook, complete Persona, prompt block, regex and variable assets
are defined here. The Dart compiler and character-card codec depend on this
package; it does not depend on either engine or format adapter.

Publish this package before its consumers. Git distribution must pin a real
published commit; an uncommitted local working tree is not a release reference.

## License

[Apache 2.0](LICENSE)
