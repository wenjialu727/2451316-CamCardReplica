# Proposal: Rebuild v2 Detection

## Why
R2 的草稿页只展示图像，无法确认名片区域。R3 把检测与透视矫正接到草稿页，让用户在保存前看到检测框、必要时手动调整四角，再产出矫正图。

## What Changes
- 新增 `QuadGeometry`（CardCore 纯几何）与单测，四角拖拽不再散落在视图里。
- 新增 `ScanDetection.swift`：`CardDetecting` / `CardCorrecting` 协议 + Vision 实现 + stub 实现。
- `ScanDraftView` 增加检测状态机（detecting / detected / missed）、四边形线框与两个动作按钮。
- 新增 `QuadAdjustView`（四角手柄、重置、取消、确认）与 `ScanCorrectedView`。
- 组合根解析 `-uiTestDetectedQuad` / `-uiTestDetectionMiss`。
- UI 测试 6 → 9（新增 T06、T06b、T20b）。

## Capabilities
- **Modified Capabilities**: `card-detection`

## Impact
- 检测与矫正复用 `CardVisionService`，阈值与面积拒绝逻辑不变，46 卡评估指标不动。
- 不触碰 OCR、字段提取、仓库与数据集。

## Out of Scope
- OCR 与字段提取（R4）、识别确认（R5）、持久化（R6）。
