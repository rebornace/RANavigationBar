# Roadmap

[English](ROADMAP.md) | [简体中文](ROADMAP.zh-CN.md)

## Done (0.1.0)

1. Public API — height / style / Liquid Glass modes
2. Core extract — proxy bar, `navigationItem` sync, scroll inset clamp, single fullscreen pop
3. Liquid Glass Enabled — clear bar glass + shared glass capsule per side (system shared-background look)
4. Demo — `Examples/RANavigationBarDemo`
5. Bundled back image — `RANavigationBarBack` asset (+ SF Symbol fallback)
6. CI — GitHub Actions builds package + demo
7. Tag **0.1.0** — ready for SPM consumption

## Done (0.1.2 / 0.1.3)

1. Shared `RANavigationBarAppearance` — height, Liquid Glass, colors, and title style set once at launch

## Done (0.1.4)

1. Collapse on scroll, matching the iOS 27 system navigation bar
2. Duo / side-status trailing button insets matched to system across fold postures

## Done (0.1.5)

1. Xcode 16 CI: hinge refresh and demo system-minimization compile without iOS 27 SDK symbols

## Done (0.1.6)

1. Duo vertical rail — hand off to system `UINavigationBar` while `verticalBarEdge` is active; proxy resumes on horizontal (`ra_usingSystemVerticalBar`)
2. Constrained style slots — `RANavigationBarSlotProviding` + per-VC / shared `slotProvider`
3. Proxy back long-press history menu (iOS 14+)
4. `hidesBarsOnSwipe` on `RANavigationController` (proxy / vertical-rail bar + toolbar)
5. Scroll fade — `RANavigationBarFadeStyle` (`none` / `scrollFade` / `solidTitleFade`) + `ra_fadeAlpha` / `ra_scrollFadeDistance`
6. Demo hubs — System Interactions, RA Interactions, Style Slots, Scroll Fade (root list)

## Style extension architecture

Layout stays inside the library. Style/content customization uses **constrained slots + tokens**, not free-form absolute positioning.

| Layer | Owner | Responsibility |
| --- | --- | --- |
| Layout core | Library | Height, safe area, scroll clamp, collapse, Duo pads, `verticalBarEdge` handoff |
| Content slots | App | Background / title views inside library-owned containers (`RANavigationBarSlotProviding`) |
| Style tokens | App defaults | Colors / fonts / Liquid Glass via `RANavigationBarAppearance` when slots are empty |
| Escape hatch | App page | `ra_prefersImmersiveNavigationBar` (keep proxy, content under chrome) / `ra_ownsNavigationChrome` (hide proxy) |

Buttons stay on `UINavigationItem`. Slots must not drive bar height or safe-area policy.

**Library-owned interactions** (not slots):

- Proxy **back long-press history** menu
- **`hidesBarsOnSwipe`** (proxy or vertical-rail bar + toolbar)
- **Scroll fade** (`ScrollFade` / `SolidTitleFade`) + opt-in `WhiteOnClear` icons

**Page-owned** (demo as patterns, not library APIs): large title header → inline title, search under chrome, title menu via `titleView`, trailing overflow → … More (all-or-nothing).

## Later

1. Optional accessory / search slot under the content row (if apps need a library host instead of page UI)
2. Snapshot / UI tests for chrome height and fade modes
3. Optional custom-drawn vertical rail (keep proxy visuals on the side) if system hand-off is not enough
