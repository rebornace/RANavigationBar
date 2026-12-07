# RANavigationBarDemo

[English](README.md) | [简体中文](README.zh-CN.md)

Sample host for `RANavigationBar`.

## Open

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Scheme: **RANavigationBarDemo**. Uses the local package at the repo root.

## Try

### Root screen

1. Prefer an **iOS 26+** simulator/device for Liquid Glass.
2. **Liquid Glass**: Off / On / System  
   - Off → opaque bar + flat buttons  
   - On → chromeless bar + one shared glass capsule per side
3. **Height**: Status+44 / System / Custom 60
4. **Collapse on scroll**: Never / Scroll down / Scroll up
5. Live **chrome metrics** under the controls (status / safe area / bar height)
6. **Library demos** (first table section):
   - **Scroll Fade** — content under clear chrome → solid (`prefersImmersive` / `fadeStyle` / `fadeIconStyle.whiteOnClear`)
7. Colorful rows — scroll under chrome; tap a row to push Detail

### Navigation bar buttons (root)

- **System** — system `UINavigationBar` compare (Liquid Glass / minimization A/B)
- **System Interactions** — plain `UINavigationController` hub
- **RA Interactions** — same scenes on `RANavigationController` (page patterns + library back history / swipe-hide)
- **Style Slots** — gradient background slot + logo `titleView` + badge trailing item
- **Push / Share** — trailing symbols for Duo side-rail A/B

### System Interactions

Large title, search (`hidesSearchBarWhenScrolling`), back history (long-press Back), title menu, item groups (… More when the group cannot fit), toolbar + `hidesBarsOnSwipe`.

### RA Interactions

Same scene list. Page-built: large title header → inline title, search tucked under chrome (pull to reveal), title menu `titleView`, overflow → only … More when actions do not all fit. Library-built: back history menu; toolbar uses system `toolbarItems` + `hidesBarsOnSwipe`.

### Detail

Push deeper, then **long-press Back** for stack history; tap Back still pops one level.

### Duo / vertical rail

When `verticalBarEdge` is active (e.g. Duo Closed), the stack hands chrome to the system bar so symbols join the side rail; proxy returns on horizontal layouts.
