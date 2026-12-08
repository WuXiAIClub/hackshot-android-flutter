# Contributing to Hackshot / PoseGuide Android Flutter

Thanks for taking the time to share feedback.

This project is source-available under PolyForm Noncommercial License 1.0.0 for code and CC BY-NC 4.0 for generated assets. It is not an OSI-standard open source project. This repository is a legacy Flutter Android source release; the current native iOS mainline is https://github.com/WuXiAIClub/hackshot.

---

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md). By participating, you agree to uphold it.

---

## Contribution scope at this stage

This repository is published for transparency, learning, auditability, and reproducible-build checks. It is not currently run as a community-developed app, and maintainers are **not accepting collaborative product development at this stage**.

At this stage, maintainers are not accepting pull requests that change app behavior, product code, or product direction without prior discussion. For feature ideas or product changes, please open an issue first so the scope can be discussed before anyone spends time on implementation.

Issues about bugs, security, privacy, licensing, documentation, or reproducible build problems are welcome. For security, privacy, license, or documentation issues, maintainers may request a minimal pull request after discussion.

---

## Official app distribution and branding

Submitting a contribution does **not** grant any right to:

- publish or manage an official Hackshot / MiaoShot / PoseGuide app;
- upload builds, change signing, or control marketplace metadata;
- represent yourself as the official Hackshot / MiaoShot team;
- use official names, icons, package identifiers, privacy/support URLs, branding, or trademarks;
- receive marketplace listing credit, release-note credit, revenue share, or any monetization right unless the maintainers separately agree in writing.

Local builds, personal device installs, learning, audit, issue reproduction, and personal non-commercial developer testing are allowed under the project licenses. Before building a fork, change your package/application ID, signing configuration, display name, icons, branding, and privacy/support URLs so it is clearly separate from the official app identity.

This repository does not grant permission to redistribute official builds, publicly distribute forks or derivative apps, publish builds to Google Play, F-Droid, APK mirrors, the App Store, or any other marketplace, charge money, include ads, or create commercial derivatives without separate written permission from the maintainers.

Commercial use requires separate written permission. This document is not legal advice; consult counsel for commercial licensing questions.

---

## Reporting bugs

Before filing a bug, please:

1. Search existing issues to avoid duplicates.
2. Reproduce on the latest exported `main` if possible.
3. Include device model, Android version, Flutter version, build type, and reproduction steps.

For **security vulnerabilities**, do **not** open a public issue. Follow [`SECURITY.md`](SECURITY.md) instead.

---

## Submitting a pull request

Because this repository is not currently run as a community-developed app and is not accepting collaborative product development at this stage, please do not open pull requests that change app behavior or product code without prior maintainer discussion.

Small documentation, typo, build-reproducibility, security/privacy, or license clarification fixes may be considered after discussion, and maintainers may invite a minimal PR.

If invited to open a PR:

1. Fork the repository and create a focused branch.
2. Build and run the app locally before pushing.
3. Run `flutter analyze` and `flutter test` where feasible.
4. Keep the change focused; one concern per PR.
5. Write a clear PR description covering what changed, why, and how you tested it.
6. Confirm you have the right to contribute the work. If your change includes third-party material, disclose its source and license.

---

## Coding style

- Follow Dart/Flutter idioms and the lints in `analysis_options.yaml`.
- Keep formatting compatible with `dart format`.
- Avoid new third-party dependencies without discussion.
- No analytics, ad SDKs, tracking SDKs, or account-system code in the camera path.
- Do not add signing keys, keystores, API credentials, service-account JSON, `.env` files, or generated private artifacts to git.

---

## Licensing of contributions

There is no separate CLA to sign at this stage.

By submitting a contribution to this repository, you confirm that:

1. you have the right to contribute the work;
2. your contribution is licensed under the same terms as the project:
   - **Code:** PolyForm Noncommercial License 1.0.0;
   - **Assets**: Creative Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0); and
3. if accepted, your contribution may be included in source-available releases maintained by the Hackshot/MiaoShot maintainers.

You retain copyright on your contribution; the project receives the license to use it under those terms. If you contribute something you do not fully own, disclose its origin and license in the PR description so compatibility can be confirmed.

Because the public license is non-commercial and the maintainers may need commercial licensing flexibility in the future, an accepted contribution may require an additional written agreement before it can be used in a commercial license or commercial distribution.
