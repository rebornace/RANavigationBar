# Roadmap

[English](ROADMAP.md) | [简体中文](ROADMAP.zh-CN.md)

## Done (0.1.0)

1. Public API — height / style / Liquid Glass modes
2. Core extract — proxy bar, `navigationItem` sync, scroll inset clamp, single fullscreen pop
3. Liquid Glass Enabled — clear bar glass + glass capsule buttons (`UIButtonConfiguration`)
4. Demo — `Examples/RANavigationBarDemo`
5. Bundled back image — `RANavigationBarBack` asset (+ SF Symbol fallback)
6. CI — GitHub Actions builds package + demo and lints the podspec
7. Tag **0.1.0** — ready for SPM consumption

## Done (0.1.2 / 0.1.3)

1. Shared `RANavigationBarAppearance` — height, Liquid Glass, colors, and title style set once at launch

## Done (0.1.4)

1. Collapse on scroll, matching the iOS 27 system navigation bar
2. Duo / side-status trailing button insets matched to system across fold postures

## Done (0.1.5)

1. Xcode 16 CI: hinge refresh and demo system-minimization compile without iOS 27 SDK symbols

## Later

1. Expanded demo scenes (immersive / own-chrome)
2. Snapshot / UI tests for chrome height modes
