# Tasks

## 1. 识别服务
- [x] 1.1 `ScanFlowError` 增加 `ocrUnavailable`
- [x] 1.2 新增 `ScanRecognition.swift`（协议 + Vision / Stub / Failing 实现）
- [x] 1.3 `ScanFlowDependencies` 增加 `recognizer`
- [x] 1.4 组合根按检测 stub 模式注入 `StubTextRecognizer`

## 2. 界面
- [x] 2.1 `ScanDraftView` 增加矫正中 / 识别中 / 识别失败三态与 `retryOcrButton`
- [x] 2.2 `ScanCorrectedView` 接收 `OcrResult?`，展示行数与原始文本（`ocrRawText`）

## 3. 预处理
- [x] 3.1 新增 `Sources/CardVision/OcrImagePreparation.swift`（默认 `.none`，不接线）

## 4. 测试
- [x] 4.1 `Package.swift` 增加 `CardVisionTests` 目标
- [x] 4.2 `TextRecognitionTests` 覆盖文本 / 置信度 / 矩形 / 均值 / Codable
- [x] 4.3 `OcrImagePreparationTests` 覆盖 `.none` 同一性、`.upscale` 比例与超限、退化尺寸

## 5. 工程与规格
- [x] 5.1 `project.pbxproj` 登记 2 个新文件
- [x] 5.2 创建 `rebuild-v2-ocr` 变更并通过 `openspec validate --all --strict`
