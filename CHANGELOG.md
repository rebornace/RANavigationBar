# Changelog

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
