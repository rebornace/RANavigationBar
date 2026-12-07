# 路线图

[English](ROADMAP.md) | [简体中文](ROADMAP.zh-CN.md)

## 已完成（0.1.0）

1. 公开 API — 高度 / 样式 / Liquid Glass 模式
2. 核心抽取 — 代理栏、`navigationItem` 同步、列表 inset clamp、单一全屏返回
3. Liquid Glass 开启路径 — 清透栏玻璃 + 同侧按钮共用胶囊玻璃（对齐系统 shared background）
4. 示例 — `Examples/RANavigationBarDemo`
5. 内置返回图标 — `RANavigationBarBack` 资源（含 SF Symbol 回退）
6. CI — GitHub Actions 编译 package + demo
7. 打 **0.1.0** tag — 可供 SPM 使用

## 已完成（0.1.2 / 0.1.3）

1. 共享 `RANavigationBarAppearance` — 启动时设一次高度、Liquid Glass、颜色和标题样式

## 已完成（0.1.4）

1. 滚动收起，对标 iOS 27 系统导航栏
2. Duo / 侧边状态岛：右侧按钮边距在各折叠姿态下对齐系统栏

## 已完成（0.1.5）

1. Xcode 16 CI：铰链刷新与示例系统收起在无 iOS 27 SDK 符号时仍可编译

## 已完成（0.1.6）

1. Duo 侧边竖栏 — `verticalBarEdge` 生效时交回系统 `UINavigationBar`，横栏姿态再切回 proxy（`ra_usingSystemVerticalBar`）
2. 受约束样式插槽 — `RANavigationBarSlotProviding` + 单页 / 共享 `slotProvider`
3. 代理栏返回长按历史菜单（iOS 14+）
4. `RANavigationController` 支持 `hidesBarsOnSwipe`（代理栏 / 竖向轨 + toolbar）
5. 滚动渐隐 — `RANavigationBarFadeStyle`（`none` / `scrollFade` / `solidTitleFade`）+ `ra_fadeAlpha` / `ra_scrollFadeDistance`
6. Demo 入口 — System Interactions、RA Interactions、Style Slots、Scroll Fade（根列表）

## 样式扩展架构

布局仍由库内收敛。样式 / 内容定制走 **受约束插槽 + token**，不做任意绝对定位。

| 层 | 归属 | 职责 |
| --- | --- | --- |
| 布局核心 | 库 | 高度、安全区、列表 clamp、收起、Duo 边距、`verticalBarEdge` 交接 |
| 内容插槽 | App | 库布局容器内的背景 / 标题视图（`RANavigationBarSlotProviding`） |
| 样式 token | App 默认 | 插槽为空时用 `RANavigationBarAppearance` 的颜色 / 字体 / Liquid Glass |
| 逃生口 | 页面 | `ra_prefersImmersiveNavigationBar`（保留代理栏、内容铺顶）/ `ra_ownsNavigationChrome`（隐藏代理栏） |

按钮继续走 `UINavigationItem`。插槽不得驱动栏高或安全区策略。

**库侧交互**（非插槽）：

- 代理栏 **返回长按历史** 菜单
- **`hidesBarsOnSwipe`**（代理栏或竖向轨 + toolbar）
- **滚动渐隐**（`ScrollFade` / `SolidTitleFade`）+ 可选 `WhiteOnClear` 图标

**页面侧模式**（Demo 示范，不是库 API）：大标题 header→行内标题、栏下搜索、titleView 标题菜单、trailing 放不下时整组收进 … More。

## 后续

1. 如有需要，再评估内容行下方的 accessory / 搜索插槽（当前用页面 UI 即可）
2. 顶栏高度与渐隐模式的快照 / UI 测试
3. 如系统交回不够，再评估自绘竖轨（保留 proxy 视觉）
