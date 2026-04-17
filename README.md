# BrowserBox Distribution

`BrowserBox/BrowserBox-distribution` is the public packaging surface for BrowserBox.

It is intentionally not a second build system and not a second release authority. The only upstream binary source is `BrowserBox/BrowserBox`.

## What This Repo Owns

- Generated package-manager metadata for:
  - Homebrew cask
  - Chocolatey package scaffold
  - Nix package scaffold
  - Linux `deb` and `rpm` package builders
- Workflows that track the latest public BrowserBox release whose public saga passed
- Manual fallback entrypoints when the upstream release pipeline needs operator intervention

## What This Repo Does Not Own

- BrowserBox binary builds
- The `browserbox.io/install.sh` and `browserbox.io/install.ps1` flows
- Install CI across package managers
- Publication into third-party ecosystems such as `homebrew/cask`, Chocolatey Community, or `nixpkgs`

## Automation Boundary

The sync workflow only advances package surfaces to the newest `BrowserBox/BrowserBox` release whose `bbx Saga Test Suite (Public Release)` workflow succeeded.

That means:

- a newer public release can exist upstream and still be ignored here
- manual `workflow_dispatch` can pin a specific tag when needed
- `repository_dispatch` is supported for future precise upstream-to-downstream handoff

## Full Install Policy

`browserbox --full-install <hostname> <email>` is the real machine-setup path. This repo does not force every package manager transaction to become an interactive privileged install step.

Instead:

- `deb` / `rpm` post-install scripts invoke `--full-install` only when `BROWSERBOX_HOSTNAME` and `BROWSERBOX_EMAIL` are provided
- Chocolatey invokes `--full-install` only when `/Hostname:` and `/Email:` package parameters are provided
- Homebrew and Nix install the binary and print the next-step command

That split is deliberate. Package managers want noninteractive, idempotent transactions. BrowserBox machine setup wants explicit operator intent.

## Current Seed State

The initial scaffold is seeded from the latest public BrowserBox release that also has a successful public saga:

- `v16.2.8`

See [packages/release/current-release.json](./packages/release/current-release.json).

