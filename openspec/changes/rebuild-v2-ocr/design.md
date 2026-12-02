# Design

## 协议注入
`TextRecognizing` 是 `@MainActor` 协议，视图只持有 `any TextRecognizing`。`VisionTextRecognizer` 内部构造 `CardVisionService` 并调用既有的 `recognizeTextAsync(in:)`，错误统一转 `ScanFlowError.ocrUnavailable`，不用 `try?` 吞错。

## UI 测试确定性
检测 stub 模式（`-uiTestDetectedQuad` / `-uiTestDetectionMiss`）同时注入 `StubTextRecognizer`：固定三行、固定置信度与归一化矩形、永不失败。`FailingTextRecognizer` 只用于失败路径的手工/后续验证，不新增启动参数。

## 识别失败不崩
`ScanDraftView` 在识别抛错时进入 `ocrFailed` 态：`draftNotice` 显示「文字识别失败，可重试」，并出现 `retryOcrButton`；重试复用已矫正图像，不重新检测、不重新矫正。

## 原始文本保真
`OcrResult` 已包含 `lines`（文本 / 置信度 / 归一化矩形）。矫正页只做展示：最多前 8 行，超出以「…」结尾；不做字段猜测，不做格式清洗。

## 预处理先不接线
`OcrImagePreparation` 默认 `.none`，直接返回同一实例；`.upscale` 仅作为后续批次的开关保留，避免重演批次 9.2 上采样导致提取召回下降的问题。
