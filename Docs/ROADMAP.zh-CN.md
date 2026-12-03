# 路线图

[English](ROADMAP.md) | [简体中文](ROADMAP.zh-CN.md)

1. **冻结 API（0.1）** — 高度 / 样式 / Liquid Glass 模式（脚手架头文件已落地）。
2. **抽取核心** — 从产品工程迁入代理栏布局、`navigationItem` 同步、列表 inset clamp；去掉 CYL / 业务依赖。
3. **手势** — 交互返回不替换系统手势 delegate；与 iOS 26+ 全屏滑返回共存。
4. **Liquid Glass 开启路径** — 材料与系统高度策略；在 Xcode 26/27 上验证，不依赖 `UIDesignRequiresCompatibility`。
5. **示例 App** — `Examples/` 下 ObjC + Swift 演示工程。
6. **打 0.1.0 tag** — 发布 SPM + CocoaPods。
