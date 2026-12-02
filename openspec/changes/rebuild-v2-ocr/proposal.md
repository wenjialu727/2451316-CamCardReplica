# Proposal: Rebuild v2 OCR

## Why
R3 的矫正页只展示矫正图，文字识别尚未接入。R4 把 OCR 接进扫描流：矫正完成后立即识别，保留原始行文本与行置信，供 R5 字段提取使用。

## What Changes
- 新增 `ScanRecognition.swift`：`TextRecognizing` 协议 + Vision 实现 + stub / failing 实现。
- `ScanFlowDependencies` 增加 `recognizer`；组合根在检测 stub 模式下注入 `StubTextRecognizer`（不新增启动参数）。
- `ScanDraftView` 增加「矫正中 / 识别中 / 识别失败可重试」三态；识别失败显式提示并可重试。
- `ScanCorrectedView` 接收 `OcrResult?`，展示「已识别 N 行文字」与前 8 行原始文本。
- 新增 `Sources/CardVision/OcrImagePreparation.swift`（默认 `.none`，本批不接线）。
- 新增 `CardVisionTests` 测试目标（2 个文件）。

## Capabilities
- **Modified Capabilities**: `ocr`

## Impact
- `CardVisionService.recognizeText` 的参数、语言列表、`usesLanguageCorrection = false` 均不变，46 卡评估指标不动。
- 不触碰字段提取、评估器、数据集、持久化。

## Out of Scope
- 字段提取与人工确认（R5）、保存与持久化（R6）、联系人导出（R7）。
