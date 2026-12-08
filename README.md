# Hackshot / PoseGuide Android Flutter (Legacy)

[![Code: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/Code-PolyForm_Noncommercial_1.0.0-blue.svg)](LICENSE)
[![Assets: CC BY-NC 4.0](https://img.shields.io/badge/Assets-CC_BY--NC_4.0-lightgrey.svg)](LICENSE-ASSETS)
[![Platform](https://img.shields.io/badge/Platform-Android-lightgrey.svg)](#requirements)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev)

> **Hackshot / PoseGuide Android Flutter** is the legacy Flutter Android source release of Hackshot: a camera app for composition tracing. It overlays composition guides, pose references, or a user-selected image on the live camera preview so you can line up a shot before taking the photo.

This repository is published for transparency, learning, auditability, reproducible-build checks, and personal non-commercial developer testing. The current native iOS mainline is maintained separately at **[WuXiAIClub/hackshot](https://github.com/WuXiAIClub/hackshot)**.

---

## Source availability and official app policy

This is a **source-available, non-commercial** release. It is **not an OSI-standard open source project**.

Allowed under the public non-commercial terms:

- local builds with Flutter/Android tooling;
- installing on your own emulator or personal device for testing;
- learning, study, audit, and issue reproduction;
- private, personal, non-commercial development experiments.

Not allowed without separate written permission from the maintainers:

- public distribution of forks or derivative apps;
- publishing builds to Google Play, App Store, F-Droid, APK mirrors, or any other marketplace;
- paid redistribution, advertising-supported forks, commercial use, or commercial derivative products;
- using the Hackshot / MiaoShot / PoseGuide names, official app identity, icons, package identifiers, marketplace metadata, privacy/support URLs, branding, or trademarks in a way that suggests an official release or endorsement.

**Commercial use requires separate written permission.** This summary is not legal advice; consult counsel for commercial licensing questions.

---

## Legacy Android status

- This repository preserves the **legacy Flutter Android implementation** (`pose_guide_app`, version `5.0.2+24`).
- Related repositories: **Native iOS mainline** — [`WuXiAIClub/hackshot`](https://github.com/WuXiAIClub/hackshot); **Android Flutter legacy** — [`WuXiAIClub/hackshot-android-flutter`](https://github.com/WuXiAIClub/hackshot-android-flutter).
- The Android package is currently `com.poseguide.app` and the launcher label is `PoseGuide`. These are legacy identifiers kept for build reproducibility, not a grant of official branding or distribution rights.
- Official release signing material is **not included**. Forks or derivative builds must use their own application ID, app name, icons, signing keys, privacy/support URLs, compliance materials, and marketplace metadata before any distribution.

---

## Features

- 📐 **77 built-in composition templates** across classic composition, golden ratio, leading lines, geometric framing, perspective, professional techniques, leg-lengthening, slimming, street-style, seated poses, travel/landscape, and expression cues.
- 🖼️ **Custom overlays** from a user-selected image.
- 🎚️ **Zoom control**, camera switching, flash mode, tap-to-focus, and save-to-gallery flow.
- 🌐 **Bilingual UI assets** for English and Simplified Chinese composition templates.
- 🧭 **Orientation-aware overlay UI** using device sensors while the app remains portrait-oriented.
- 🔒 **Privacy-first camera path**: no account system, no ads, and no analytics SDKs in this export.

---

## Requirements

- Flutter SDK compatible with Dart `^3.10.8` (see `pubspec.yaml`).
- Android SDK / Android Studio.
- Java 17.
- Android Gradle Plugin `8.11.1` and Kotlin `2.2.20` are declared in `android/settings.gradle.kts`.
- A device/emulator with camera support for runtime testing.

---

## Build steps

```bash
# 1. Clone this repository or your fork
git clone https://github.com/WuXiAIClub/hackshot-android-flutter.git
cd hackshot-android-flutter

# 2. Fetch Flutter dependencies
flutter pub get

# 3. Static analysis
flutter analyze

# 4. Run tests
flutter test

# 5. Build a debug APK
flutter build apk --debug
```

For a personal-device debug install:

```bash
flutter run
```

For any fork or derivative app intended for distribution, first change:

- `applicationId` / namespace in `android/app/build.gradle.kts`;
- launcher label in `android/app/src/main/AndroidManifest.xml`;
- app icons and branding under `android/app/src/main/res/`;
- signing configuration and release keys;
- privacy policy, support contact, store listing, and compliance materials.

Do not use debug signing for distributed releases.

---

## Project structure

```text
hackshot-android-flutter/
├── lib/                         # Flutter/Dart app source
│   └── main.dart                # Legacy single-file implementation
├── android/                     # Flutter Android shell
│   └── app/                     # Android manifest, Gradle config, resources
├── assets/compositions/         # Runtime catalog + referenced composition assets
│   └── catalog.json             # 77 composition entries
├── test/                        # Flutter smoke test
├── pubspec.yaml                 # Flutter dependencies and asset declarations
├── pubspec.lock                 # Locked pub dependency versions
├── LICENSE                      # PolyForm Noncommercial 1.0.0 for code
├── LICENSE-ASSETS               # CC BY-NC 4.0 scope for assets
└── NOTICE                       # Attribution and official-identity notes
```

This clean export intentionally excludes the private repository's history, generation scripts, demo/intermediate asset workspaces, and unrelated platform folders (`ios/`, `macos/`, `windows/`, `linux/`, `web/`).

---

## Android permissions

The Android manifest declares camera and storage/photo permissions used by the legacy Flutter app:

- `android.permission.CAMERA` — live camera preview and capture.
- `android.permission.WRITE_EXTERNAL_STORAGE` / `READ_EXTERNAL_STORAGE` — legacy gallery save/access behavior on older Android versions.

Modern Android photo/media permission behavior is mediated by Flutter plugins such as `permission_handler`, `image_picker`, and `image_gallery_saver_plus`.

---

## Dependencies

Direct runtime dependencies are declared in `pubspec.yaml` and locked in `pubspec.lock`:

- `camera`
- `image_gallery_saver_plus`
- `permission_handler`
- `url_launcher`
- `sensors_plus`
- `image_picker`
- `cupertino_icons`

Development dependencies:

- `flutter_test`
- `flutter_lints`

Third-party dependencies remain under their own licenses. Review `pubspec.lock` and package metadata before redistributing any build.

---

## Contributing

This repository is currently a legacy source-available release, published for transparency, learning, auditability, and reproducible-build checks. It is not currently run as a community-developed app, and maintainers are **not accepting collaborative product development** at this stage.

Security, privacy, licensing, documentation, and reproducible-build issues are welcome as issues. Maintainers may request a minimal pull request after discussion. Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) before opening an issue or PR.

For security issues, follow [`SECURITY.md`](SECURITY.md) instead of opening a public issue.

---

## License

Hackshot / PoseGuide Android Flutter uses separate licenses for code and generated assets:

- **Source code:** PolyForm Noncommercial License 1.0.0 (see [`LICENSE`](LICENSE)). Non-commercial local builds, learning, audit, issue reproduction, and personal developer testing are allowed. Commercial use, public distribution of forks or derivative apps, marketplace publication, paid redistribution, and ad-supported forks require separate written permission.
- **Assets:** composition templates, images, and accompanying text in `assets/compositions/` are licensed under Creative Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0; see [`LICENSE-ASSETS`](LICENSE-ASSETS)).

The Hackshot / MiaoShot / PoseGuide brand, app names, icons, package identifiers, official app identity, marketplace listings, and trademarks are not granted by these licenses. See [`NOTICE`](NOTICE) for attribution notes.
