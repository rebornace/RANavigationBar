# 路线图

[English](ROADMAP.md) | [简体中文](ROADMAP.zh-CN.md)

## 已完成（0.1.0）

1. 公开 API — 高度 / 样式 / Liquid Glass 模式
2. 核心抽取 — 代理栏、`navigationItem` 同步、列表 inset clamp、单一全屏返回
3. Liquid Glass 开启路径 — 清透栏玻璃 + 胶囊玻璃按钮（`UIButtonConfiguration`）
4. 示例 — `Examples/RANavigationBarDemo`
5. 内置返回图标 — `RANavigationBarBack` 资源（含 SF Symbol 回退）
6. CI — GitHub Actions 编译 package + demo，并 lint podspec
7. 打 **0.1.0** tag — 可供 SPM 使用

## 已完成（0.1.2 / 0.1.3）

1. 共享 `RANavigationBarAppearance` — 启动时设一次高度、Liquid Glass、颜色和标题样式

## 已完成（0.1.4）

1. 滚动收起，对标 iOS 27 系统导航栏
2. Duo / 侧边状态岛：右侧按钮边距在各折叠姿态下对齐系统栏

## 已完成（0.1.5）

1. Xcode 16 CI：铰链刷新与示例系统收起在无 iOS 27 SDK 符号时仍可编译

## 后续

1. 扩展示例（沉浸 / own-chrome）
2. 顶栏高度模式的快照 / UI 测试
