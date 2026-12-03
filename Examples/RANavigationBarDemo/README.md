# RANavigationBarDemo

[English](README.md) | [简体中文](README.zh-CN.md)

Sample host for `RANavigationBar`.

## Open

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Uses the local Swift package at the repo root (`../../`). Shared scheme: **RANavigationBarDemo**.

Launch applies `RANavigationBarAppearance.shared()`. The segmented controls then assign height and Liquid Glass on that one navigation stack, which stops following later global geometry changes.

## Try

1. Prefer an **iOS 26+** simulator/device for Liquid Glass.
2. **Liquid Glass**: Off / On / System  
   - Off → opaque bar + flat buttons  
   - On → clear bar glass + glass capsule buttons
3. **Height**: Status+44 / System / Custom 60
4. Push detail and swipe back (fullscreen pop)
