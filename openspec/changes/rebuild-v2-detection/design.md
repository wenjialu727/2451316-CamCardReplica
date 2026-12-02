# Design

## 协议注入
`CardDetecting` / `CardCorrecting` 都是 `@MainActor` 协议。视图只持有协议，Vision 调用全部包在 `Task.detached` 中，输入输出都是 `SendableCGImage` / `NormalizedQuad`。

## 阈值与面积规则只有一处
`VisionCardDetector` 直接调用 `CardVisionService.detectCardRect`，`VisionCardCorrector` 直接调用 `perspectiveCorrect(_:quad:)`；iOS 层不复制任何阈值常量，保证 46 卡评估指标与批次 R2 完全一致。

## 纯几何下沉 CardCore
`QuadGeometry` 只做 clamp、视图坐标 → 归一化坐标（y 翻转）、拖角后保持角点顺序。因为 `NormalizedQuad` 属于 CardVision（依赖 CardCore），CardCore 版本使用 `QuadPoints` 元组签名，app 层再用一个扩展把元组映射回 `NormalizedQuad`，避免反向依赖与结构体复制。

## 检测状态机与竞态
草稿页用 `detectionToken`（UUID）守卫异步回调：进入页面写入新 token，回调返回时 token 不匹配就丢弃结果，避免快速重拍/返回后的脏写。

## 检测失败不阻断
`missed` 状态不画框，提供「继续用整图」（直接矫正原图）与「手动框选」（以 `defaultCentered` 打开调整页）。矫正失败时回退原图。

## 导航
草稿页 → 调整页 / 矫正页都用 `navigationDestination(isPresented:)`；调整页确认后回写 quad 但不重新检测；矫正页「重拍 / 重新选择」直接回采集入口。
