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

## Done (main, after 0.1.1)

1. Shared `RANavigationBarAppearance` — one launch-time setup for height, Liquid Glass, colors, and title style
2. Drop CocoaPods as a publish channel (trunk is read-only as of 2 December 2026)

## Later

1. Expanded demo scenes (immersive / own-chrome)
2. Snapshot / UI tests for chrome height modes
