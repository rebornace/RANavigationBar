# Changelog

## Unreleased

### Added
- Immersive cover layout: `ra_prefersImmersiveNavigationBar` keeps the proxy bar and skips library safe-area / scroll-inset / top-constraint push so content can start at `y = 0` (independent of `ra_ownsNavigationChrome`, which still hides the proxy)
- Opt-in fade icons: `RANavigationBarFadeIconStyle` (`unchanged` / `whiteOnClear`) — ScrollFade clears use white template icons, solid chrome restores `AlwaysOriginal` (skipped under Liquid Glass). Demo Scroll Fade uses immersive + `whiteOnClear`
- Same-frame `ra_syncTitleText:` while updating fade alpha

### Changed
- Drop CocoaPods: remove `RANavigationBar.podspec` and CI `pod lib lint` (SPM only)
- `ra_ownsNavigationChrome` default is `NO` (no longer mirrors immersive)
- Unset `ra_fadeAlpha` starts at `0` for fade styles (`1` only for `None`)

## 0.1.6

### Added
- Duo / iOS 27 vertical rail: when `verticalBarEdge` is leading/trailing, `RANavigationController` hides the proxy bar and shows the system `UINavigationBar` so SF Symbol items join the side rail; returns to proxy chrome when the edge clears (`ra_usingSystemVerticalBar`)
- Constrained style slots: `RANavigationBarSlotProviding` + per-VC / shared `slotProvider` for library-owned background and title containers; buttons stay on `UINavigationItem`. Demo: palette button → gradient + logo titleView + badge trailing item
- Demo: System Interactions hub (plain `UINavigationController`) for large title, search, back history menu, title menu, item groups / overflow, and toolbar + swipe-to-hide
- Demo: RA Interactions hub — same scenes rebuilt with `RANavigationController` + page-level `titleView` / header / toolbar customization for side-by-side freedom comparison
- Proxy back button: long-press shows system-like stack history menu (`UIDeferredMenuElement` → `popToViewController:`) while tap still pops one level (iOS 14+)
- `hidesBarsOnSwipe` on `RANavigationController`: swipe up hides proxy (or vertical-rail) bar + toolbar together; swipe down / top restores; progressive minimization is suspended while swipe-hide is on
- Scroll fade chrome: `RANavigationBarFadeStyle` (`none` / `scrollFade` / `solidTitleFade`) + `ra_fadeAlpha` / `ra_scrollFadeDistance` — background/title opacity follows scroll (button tints unchanged). Demo: root list **Library demos → Scroll Fade**
- Demo: RA Interactions overflow is all-or-nothing (whole trailing set → … More); search tucks under opaque chrome and pulls out on scroll; toolbar uses system `toolbarItems` + library `hidesBarsOnSwipe`

### Fixed
- Proxy title layout: when symmetric margins would crush the title (many trailing items / Duo pads), fall back to the leftover gap between left and right so the title stays visible
- Proxy forwards `UIBarButtonItem.menu` onto rebuilt bar buttons (overflow / more menus)
- Vertical-rail handoff with Liquid Glass On stays chromeless (no white bar fill) and re-enables `hidesSharedBackground = NO` so side-rail buttons get system glass platters
- Vertical-rail scroll collapse clears opaque chrome fully (clear 1×1 background image + no scroll-edge frost) and leaves side-rail buttons visible; title fades/lifts with scroll progress; UIKit `navigationBarMinimization` stays off so the rail is not treated like a top bar
- Style / screen-size changes refresh content insets again (undo proxy `contentInsetAdjustmentNever` clamps on vertical-rail handoff; re-pin on `viewWillTransition` / safe-area / hinge)
- Vertical-rail mode drops the custom top chrome underlay / clears the nav controller’s white fill so a minimized system bar does not leave a stuck white band

### Changed
- Liquid Glass bar buttons: same-side items share one capsule background (system shared-background look) instead of each using a separate `glassButtonConfiguration`
- Liquid Glass button geometry matches system platter metrics (44× platter pinned to content-row top, solo 44 circle / 36 item, grouped image+14 with 16pt spacing)
- Liquid Glass chrome stays chromeless by default (no full-bar glass plate — only button platters); demo A/B uses `.label` tint + system height like UINavigationBar
- Liquid Glass / chrome horizontal insets track measured UINavigationBar button edges (demo metrics `btnPad`) instead of guessing extra inward pad

## 0.1.5

### Fixed
- Build on Xcode 16 / pre-iOS 27 SDKs: resolve `UIHingeInteraction` at runtime instead of referencing the type directly
- Demo system-compare minimization compiles out when the iOS 27 SDK headers are absent

## 0.1.4

### Added
- Collapse on scroll: `minimizationBehavior` / `minimizationRestoration` on `RANavigationBarAppearance`, `ra_minimizationBehavior` / `ra_minimizationRestoration` per page (Swift: `minimization`, `restoration`). The bar follows the finger while collapsing, comes back with a short animation, and the safe area and scroll insets shrink with it. Off by default
- Demo: system `UINavigationBar` compare scene and live chrome metrics (status frame vs safe area)

### Fixed
- iPhone Duo / side-status chrome: trailing bar buttons track live `safe.right + 16` so spacing matches the system bar across fold postures. When `safe.right` is unreported (portrait time|wifi capsule), use a ~144pt island fallback instead of over-padding into the title
- Duo open/half-open windows that report landscape aspect (`w > h`) still use trailing `+16` (same as system), not the old `+4` shortcut
- Collapse no longer freezes mid-drag; top safe area stays pinned while the bar moves
- List content stays full-bleed (no horizontal inset / sideways scroll) while bar buttons clear the side island

## 0.1.3

### Changed
- README and demo docs simplified: install, global appearance, per-stack/per-page overrides
- Fixed Objective-C import example: use `@import RANavigationBar;` (SPM does not expose `<RANavigationBar/RANavigationBar.h>`)

## 0.1.2

### Added
- `RANavigationBarAppearance.sharedAppearance` — set height, Liquid Glass, background, title, and tint once at launch. New navigation controllers copy the geometry; later global changes update stacks that have not assigned their own height or Liquid Glass mode

### Changed
- Docs describe Swift Package Manager as the install path for Objective-C and Swift. CocoaPods trunk no longer accepts new pods

## 0.1.1

### Fixed
- Build on Xcode/SDKs before iOS 26: Liquid Glass symbols (`UIGlassEffect`, `glassButtonConfiguration`) are compiled out via `RANAV_HAS_IOS26_SDK`, with blur / flat fallbacks
- CocoaPods trunk validation builds from the tag, so this release is the first with the fix

## 0.1.0

### Added
- Configurable height strategies (`status + 44`, system, custom)
- Liquid Glass modes (`disabled` / `enabled` / `system`) with iOS 26+ `UIGlassEffect` bar and glass capsule buttons
- Per-VC `RANavigationProxyBar`, scroll inset clamp, single fullscreen pop gesture
- Bundled template back image `RANavigationBarBack` (SF Symbol fallback)
- Swift helpers via `RANavigationBarSwift`
- Demo app under `Examples/RANavigationBarDemo`
- GitHub Actions CI (package + demo + podspec lint)
