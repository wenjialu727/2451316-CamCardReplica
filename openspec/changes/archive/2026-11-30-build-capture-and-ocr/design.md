# Design: Build Capture & OCR

## Decisions

### D1: 引擎锁定 — iOS Vision 主选（2026-10-26）
- 依据：内置离线、零第三方依赖、VNDetectRectanglesRequest 与 VNRecognizeTextRequest 同框架闭环、Apple 官方有名片/收据结构化识别用例；ML Kit 仅作备选对照，若 40 张实测准确率不足再评估。

### D2: OCR 参数与中文限制
- `recognitionLanguages = ["zh-Hans", "en-US"]`、`recognitionLevel = .accurate`、`usesLanguageCorrection = false`。
- Apple 文档：Vision 对中文不支持语言校正/customWords；专有名词（人名/公司名）纠错由 W4 字段提取层承担（规则/词典），不依赖引擎。

### D3: 中间态模型进 CardCore
- `OcrResult`（行列表 + 源图文件名）、`OcrResult.Line`（text/confidence/normalizedRect）、`OcrResult.NormalizedRect`（0...1，原点左下，与 Vision 约定一致）放 CardCore：Codable/Sendable，可被 `swift test` 直接覆盖，不依赖 Vision framework，W4 提取器与 W5 持久化直接复用。

### D4: 检测失败不阻断
- 未检测到名片区域时保留原图继续 OCR，结果中体现（cardRect == nil），便于误差分析（T06 允许人工介入）。

### D5: 相册导入全链路（模拟器可验证）
- PhotosPicker 导入 → UIImage 解码 → detect → perspectiveCorrect → recognizeText → ScanResultView 展示原图/矫正图/OCR 行级文本与置信度（T05→T06→T07 中间态可见）。
- 相机拍摄入口保留并提示真机接入（模拟器无相机；AVCaptureSession 取景 UI 留 W3 真机 pass）。

### D6: 同步执行与后续队列化
- Vision 调用为同步阻塞，dataset 级图像（≤720x440）单张耗时可控，W3 骨架先直接调用并注释后续移入专用队列。

## State Transitions

- `ScanEntryView`：`idle → processing → result/error`（导入项变更触发）。
- 管线阶段：`original → (rect detected?) → corrected → OcrResult`；任一步失败进入 error 态且不产生部分保存。
- `ScanResultView`：只读展示中间态，保存/编辑在 W4 接入。
