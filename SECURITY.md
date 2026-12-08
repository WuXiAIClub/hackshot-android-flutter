# Security Policy

Thanks for helping keep Hackshot / PoseGuide users safe.

## Supported versions

This repository is a legacy Flutter Android source release. Security fixes may be applied to the latest exported line when feasible; older private-history builds are not supported.

| Version | Supported |
| ------- | --------- |
| 5.0.x Android Flutter source export | ✅ critical fixes when feasible |
| older/private-history builds | ❌ |

The current native iOS mainline lives at https://github.com/WuXiAIClub/hackshot.

## Reporting a vulnerability

**Please do not open a public GitHub issue for security problems.**

Use GitHub Security Advisories on the public repository after it is created. Until then, open a minimal public issue saying only *"I'd like to report a security issue privately, please get in touch"* — a maintainer will respond with an alternative channel. Do **not** include vulnerability details in the public issue.

Include:

- A description of the issue and impact.
- Steps to reproduce, proof of concept, screenshots, or a short video if useful.
- App version/build, Android version, device model, and whether the issue reproduces on a local debug build.
- Any suggested mitigation.

## Response targets

We aim for the following turnaround on good-faith reports:

- **Acknowledged:** within 7 calendar days of receipt.
- **Triage decision:** within 14 calendar days.
- **Fix for critical issues:** within 30 calendar days of confirmation, where feasible.

## Scope

In scope:

- Code in this repository that ships in the legacy Flutter Android app.
- Android build configuration in `android/`.
- Runtime assets under `assets/compositions/`.

Out of scope:

- Issues in third-party dependencies that this app does not bundle directly.
- Social-engineering attacks against maintainers or contributors.
- Forks, derivative builds, or marketplace listings not controlled by the maintainers.

## Safe harbour

We support good-faith security research. If you make a sincere effort to comply with this policy, we will not pursue or support legal action against you for accidental, good-faith violations.
