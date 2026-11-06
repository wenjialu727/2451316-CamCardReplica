# Data Model Specification (Delta)

## Purpose
ADDED 增量契约：OCR 中间态模型（Feature 4 的 T07 输出载体）。

## ADDED Requirements
### Requirement: OcrResult intermediate state
系统 SHALL 用 OcrResult 保存 OCR 的原始行级输出（中间态），包含 lines 与可选的 sourceImageFileName；不得在识别阶段做字段级加工（加工归 W4 字段提取层）。

#### Scenario: Empty recognition
- **WHEN** 图像未识别出任何文本
- **THEN** OcrResult 为空且 isEmpty 为真，recognizedText 为空字符串

#### Scenario: Raw text in reading order
- **WHEN** 识别出多行文本
- **THEN** recognizedText 按行顺序以换行拼接，且每行保留文本、置信度与归一化框

### Requirement: Line-level confidence
每行 SHALL 携带置信度（0...1）与归一化包围框（0...1，原点左下，与 Vision 约定一致）；averageConfidence 为行置信度均值，空结果时为 0。

#### Scenario: Confidence average
- **WHEN** 存在多行
- **THEN** averageConfidence 等于各行置信度均值

### Requirement: Codable persistence contract
OcrResult SHALL 遵循 Codable 与 Sendable，作为误差分析与 W4/W5 持久化的编码契约。

#### Scenario: Round trip
- **WHEN** 编码再解码一个 OcrResult
- **THEN** 文本、置信度、归一化框与源图文件名全部一致
