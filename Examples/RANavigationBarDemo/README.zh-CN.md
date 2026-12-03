# RANavigationBarDemo

[English](README.md) | [简体中文](README.zh-CN.md)

`RANavigationBar` 示例宿主。

## 打开

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

通过本地 SPM 引用仓库根目录（`../../`）。共享 Scheme：**RANavigationBarDemo**。

启动时会设置 `RANavigationBarAppearance.shared()`。分段控件再改这一条导航栈的高度和 Liquid Glass，之后这条栈不再跟随全局几何变化。

## 试用

1. 体验 Liquid Glass 请用 **iOS 26+** 模拟器/真机。
2. **Liquid Glass**：Off / On / System  
   - Off → 不透明栏 + 扁平按钮  
   - On → 清透栏玻璃 + 胶囊玻璃按钮
3. **Height**：Status+44 / System / Custom 60
4. Push 详情后全屏右滑返回
