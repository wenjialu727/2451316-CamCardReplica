# Tasks

## 1. 检测器
- [x] 1.1 新增 `OrientationResult` / `OrientationDetecting` / `VisionOrientationDetector` / `StubOrientationDetector`
- [x] 1.2 四候选按前 3 行平均置信度打分，最高分需比 0° 高 ≥ 0.10
- [x] 1.3 旋转复用 `CardVisionService.rotate`，不新引依赖

## 2. 接线
- [x] 2.1 `ScanFlowDependencies` 增加 `orientationDetector`
- [x] 2.2 `AppDependencies` 默认 Vision、`-uiTestOrientationRotated` 注入 90° stub、Vision stub 场景注入 0°
- [x] 2.3 `ScanDraftView` OCR 前检测并按角度旋转
- [x] 2.4 `CardConfirmView` 传入角度并渲染 `autoRotatedMarker`（0° 不显示）

## 3. 测试
- [x] 3.1 `OrientationDetectorTests` 5 例（90 胜出 / 相近 / 阈值 / stub / 0° 闩锁）
- [x] 3.2 UI `testConfirmShowsAutoRotatedMarker` / `testConfirmHidesMarkerWithoutRotation`

## 4. 工程与文档
- [x] 4.1 pbxproj 登记 `OrientationDetector.swift`
- [x] 4.2 追踪表补两行；方案文件 §6 待办更新
