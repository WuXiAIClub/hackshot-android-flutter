# Changelog

All notable changes to the **Hackshot / PoseGuide Android Flutter legacy source release** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## 5.0.2+24 - 2026-06-13

### Added

- Initial clean source-available export of the legacy Flutter Android app.
- Included Flutter/Dart source, Android shell, locked pub dependencies, tests, and the runtime composition catalog/assets referenced by `assets/compositions/catalog.json`.
- Added source-available/non-commercial governance docs, PolyForm Noncommercial code license, CC BY-NC asset license, security policy, and contribution guidelines.

### Removed from export

- Historical git history from the private repository.
- Generation scripts and intermediate/demo asset workspaces.
- Unrelated platform folders (`ios/`, `macos/`, `windows/`, `linux/`, `web/`).
- Signing material and release credentials; release signing is not included.

### Notes

- This is a legacy Flutter Android source release. The current mainline app is the native iOS project at https://github.com/WuXiAIClub/hackshot.
