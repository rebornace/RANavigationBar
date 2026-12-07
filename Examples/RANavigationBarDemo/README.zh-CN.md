# RANavigationBarDemo

[English](README.md) | [简体中文](README.zh-CN.md)

`RANavigationBar` 示例宿主。

## 打开

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Scheme：**RANavigationBarDemo**。使用仓库根目录的本地包。

## 试用

### 根页

1. 体验 Liquid Glass 请用 **iOS 26+** 模拟器/真机。
2. **Liquid Glass**：Off / On / System  
   - Off → 不透明栏 + 扁平按钮  
   - On → 通透栏 + 同侧按钮共用一块胶囊玻璃
3. **Height**：Status+44 / System / Custom 60
4. **Collapse on scroll**：Never / Scroll down / Scroll up
5. 控件下方有实时 **chrome 指标**（status / safe area / 栏高）
6. **Library demos**（列表第一节）：
   - **Scroll Fade** — 内容铺在透明栏下 → 实色（`prefersImmersive` / `fadeStyle` / `fadeIconStyle.whiteOnClear`）
7. 彩色行 — 滚到栏下；点行 Push 详情

### 根页导航按钮

- **System** — 系统 `UINavigationBar` 对照（Liquid Glass / 收起 A/B）
- **System Interactions** — 纯系统 `UINavigationController` 交互集
- **RA Interactions** — 同样场景跑在 `RANavigationController`（页面模式 + 库的返回历史 / 滑动隐藏）
- **Style Slots** — 渐变背景插槽 + logo `titleView` + 角标 trailing
- **Push / Share** — 右侧符号，方便 Duo 侧栏对照

### System Interactions

大标题、搜索（`hidesSearchBarWhenScrolling`）、返回长按历史、标题菜单、item groups（整组放不下时收成 … More）、工具栏 + `hidesBarsOnSwipe`。

### RA Interactions

同一套场景列表。页面实现：大标题 header→行内标题、搜索藏在栏下（下拉抽出）、titleView 标题菜单、放不下时整组只留 … More。库实现：返回历史菜单；工具栏用系统 `toolbarItems` + `hidesBarsOnSwipe`。

### 详情页

继续 Push，然后 **长按返回** 打开栈历史；轻点仍只返回一层。

### Duo / 竖向轨

`verticalBarEdge` 生效时（如 Duo Closed）交回系统栏，符号进侧栏；横栏姿态再切回 proxy。
