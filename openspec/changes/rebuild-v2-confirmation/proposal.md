# Proposal: Rebuild v2 Confirmation

## Why
R5 之后 OCR 与结构化抽取已可用，但旧确认页（ScanCorrectedView）只显示矫正图与 OCR 前几行，无法人工修正，也没有保存路径。R6 把抽取结果接到可编辑确认页：用户校正后才写仓库，保存成功回到名片夹并立即可见（T11/T12）。

## What Changes
- `ScanConfirmViewModel` 注入 `Clock` / `Identifier`（带默认值），保存时显式传 `id` / `createdAt`，图片名改用注入的 ID；新增 `source(for:)` / `reviewCount` / `hasReview`。
- `ScanCorrectedView` 改名为 `CardConfirmView` 并重写：14 个可编辑字段、溯源小字、待复核高亮、未归类行、取消/保存与图片失败 alert。
- `ScanFlowDependencies` 增加抽取器、仓库、图床、时钟、ID；`ScanDraftView` 识别后抽取并 push 确认页；`ScanEntryView` / `CardListView` 增加 `onSaved` 回调链回到列表并刷新。
- `AppDependencies` 解析 `-uiTestEmptyStore`，并把仓库/图床/时钟/ID 传入扫描流程。
- 删除死文件 `iOS/ScanConfirmView.swift`，pbxproj 同步改名与移除。
- 新增 2 个 UI 用例 + 3 个 VM 单测。

## Capabilities
- **Modified Capabilities**: `confirmation`

## Impact
- 不改抽取规则、数据集、CI 脚本与仓库事务语义；`PhoneRule` 不动。
- 确认页保存仍遵循「卡写失败删图、图写失败置空提示」的既有契约。

## Out of Scope
- 真实方向检测与「已自动旋转」标记（需管线方向判据，留 R7/R8）。
- 搜索与联系人导出（R7）。
