# Proposal: Rebuild v2 Orientation

## Why
R3 起扫描管线没有可信的方向判据，确认页也一直没有「已自动旋转」标记。R8.2 用真实 OCR 信号补上方向检测，并让标记由检测角度驱动（0° 不显示），不做任何硬编码。

## What Changes
- 新增 `Sources/CardVision/OrientationDetector.swift`：`OrientationResult` / `OrientationDetecting` / `VisionOrientationDetector` / `StubOrientationDetector`。
- 判据只允许两类中的 B 类：0/90/180/270 四个候选各识别一遍，取前 3 行平均置信度最高者；最高分须比 0° 至少高 `0.10`，否则保留 0°。
- `ScanFlowDependencies` 增加 `orientationDetector`；`AppDependencies` 默认注入 `VisionOrientationDetector`，`-uiTestOrientationRotated` 注入 90° stub，其余 Vision stub 场景注入 0° stub。
- `ScanDraftView` 在 OCR 前检测方向并按角度真正旋转图像；`CardConfirmView` 传入角度并显示 `autoRotatedMarker`，0° 不渲染。
- 测试：5 个方向检测单测 + 2 个 UI 用例。

## Capabilities
- **Modified Capabilities**: `card-detection`

## Impact
- `VisionOrientationDetector` 依赖 `CardVisionService.rotate` 与同步 `recognizeText`（即 R4 的识别引擎），不新建识别器。
- 评估器走 `CardVisionService` 直调路径，不经过 `ScanDraftView`，因此 46 卡指标不受影响。

## Out of Scope
- 图像自动裁剪、相机实时方向锁定。
- 旧判据（图像几何宽高比、fieldHits 计数）继续禁用。
