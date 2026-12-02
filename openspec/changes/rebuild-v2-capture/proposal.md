# Proposal: Rebuild v2 Capture

## Why
R1 的扫描页只是占位页，无法真正获取图像。R2 用可注入的相机网关替换占位实现，让拍照与相册导入两条入口真实可用，并为后续检测/矫正批次提供稳定的图像输入。

## What Changes
- 新增 `CameraGateway` 协议与 AVFoundation / Stub 两个实现，相机能力不再由视图直接持有。
- 新增 `ScanFlowDependencies` 承载相机网关与图片导入器，组合根按 launch argument 选择 stub。
- `ScannerPlaceholderView` 替换为 `ScanEntryView`（拍照 / 相册导入）。
- 新增 `CameraCaptureView`：权限三态、预览、快门、重拍、使用照片、取消。
- 新增 `ScanDraftView`：图像草稿态与「检测与矫正将在 R3 接入」说明。
- UI 测试从 2 个增加到 6 个（T02 调整，新增 T03 / T04 / T05 / T20a）。

## Capabilities
- **Modified Capabilities**: `card-capture`

## Impact
- 不新增 Info.plist 键；相册导入使用系统 PHPicker，不需要相册权限描述。
- 不触碰检测、矫正、OCR、仓库写入与数据集。

## Out of Scope
- 名片区域检测、透视矫正、OCR、字段提取、确认保存。
