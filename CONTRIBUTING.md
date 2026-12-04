# Contributing to Gita

Gita is a native macOS app (Swift 6, AppKit, SwiftPM; Sparkle 2 for updates).

## Setup

```sh
brew install swiftlint node
scripts/install-periphery.sh
scripts/install-hooks.sh
scripts/build.sh && scripts/install.sh
```

Xcode 26 or later (Swift 6.2) is required. Use `scripts/test.sh` and `scripts/quality.sh` (they select Xcode's toolchain without changing `xcode-select`).

## Quality gate & architecture

`scripts/quality.sh` is the source of truth (format, SwiftLint `--strict`, secrets, `scripts/policy_check.py`, string catalogs, tests + coverage, complexity/Halstead/CRAP, Periphery dead code, `scripts/architecture.py` dependency cycles, jscpd duplication). Pass `--no-tests` for a quick check.
