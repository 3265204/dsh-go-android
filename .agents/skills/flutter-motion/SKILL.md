---
name: flutter-motion
description: "实现或审查 DSH Go Android 的 Flutter 弹窗、底部弹层、页面过渡、手势与滚动反馈。用于统一组件样式、排查动效不一致、减弱动画和绘制性能问题。"
---

# 弹层与动效

## 选择入口

| 场景 | 复用组件 | 核对重点 |
| --- | --- | --- |
| 确认、警告或短输入 | [showAppDialog](../../../src/flutter/lib/ui/common/app_dialog.dart) | 保留返回值、取消与遮罩语义。危险操作不能把关闭解释为确认。 |
| 从底部展开的选择或编辑 | [showAppSheet](../../../src/flutter/lib/ui/common/app_sheet.dart) 和 [SheetTitleBar](../../../src/flutter/lib/ui/common/sheet_title_bar.dart) | 沿用安全区、键盘避让、拖动和关闭策略；不要叠加第二个把手。 |
| 有未保存内容的弹层 | [SheetDismissal 与 SheetDragHolds](../../../src/flutter/lib/ui/common/sheet_dismissal.dart) | 拖动、遮罩和系统返回都要经过相同的放弃确认，不能丢失输入。 |
| 页面推入、引导步骤 | [页面转场](../../../src/flutter/lib/ui/theme/page_transitions.dart) 和 [AppMotion](../../../src/flutter/lib/ui/theme/motion.dart) | 前进与返回对称，快速点击不能重复导航，停止动画后终态可读。 |

检查遗漏时，从业务目录搜索 `showDialog`、`showModalBottomSheet`、`DialogRoute`、`OverlayEntry` 和自绘遮罩。逐个追到实际入口，区分公共组件内部调用、系统弹窗、菜单、预览和业务对话框。只统一承担相同交互职责的窗口，不以匹配数量决定替换。

## 样式与动效

- 用 [AppShape 和 AppSpace](../../../src/flutter/lib/ui/theme/shapes.dart)、主题色、排版和 `AppIcons`。对话框与底部弹层使用对应的公共形状。文字按钮内容居中，保留系统字号和语义标签。
- 按压用 `AppMotion.press`，短反馈用 `quick`，展开收起用 `standard` 或 `collapse`。通过 `AppMotion.of(context, duration)` 获取实际时长；公共路由已处理过渡时，不再套一层入场动画。
- `AppMotion.reduced(context)` 为真时停止循环动画和定时器，直接显示稳定终态。零时长尺寸变化优先用 `ExpandReveal` 或 `SmoothSize`。
- 灵动档的回弹曲线只用于位移或缩放；透明度走单调曲线，避免超出 0 到 1。松手后用 `AppMotion.settle` 接续位移与速度，落点可见时传 `landing: true`。
- 把静态内容传给 `AnimatedBuilder.child`，优先改变绘制而非逐帧重排。聊天列表和内部滚动区保留 `OverscrollForwarder` 所需的越界通知，不直接套 `AppMotion.scrollPhysics`。不要给流式正文叠加逐字特效。

## 回归

从仓库根目录运行 `make setup-flutter`，然后在 `src/flutter/` 运行 `flutter test --no-pub ../../test/flutter/onboarding/consent_sheets_test.dart` 等与改动对应的用例。覆盖窄屏、横屏、深浅色、大字号、键盘弹出、移除动画和快速返回。核对焦点、未保存输入、返回值和授权流程，不仅比较截图。重建次数能解释负载变化，不能代替真机帧耗时。
