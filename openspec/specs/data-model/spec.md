# Data Model Specification

## Purpose
规定名片数字化工作流的数据契约：BusinessCard 记录的结构、缺字段规则、确定性展示与校验，以及可持久化的编码约定（为 Feature 9 的本地持久化提供地基）。

## Requirements
### Requirement: BusinessCard record
系统 SHALL 以结构化 BusinessCard 记录保存名片，包含 id、name、company、jobTitle、department、mobile、phone、fax、email、email2、website、address、tags、notes、originalImageFileName、processedImageFileName、createdAt。

#### Scenario: Record creation
- **WHEN** 创建一张名片记录
- **THEN** 生成唯一 id 与 createdAt，其余字段默认为空

### Requirement: Missing fields are allowed
所有字段 SHALL 允许为空；保存与显示不得自动填充空字段，不得编造名片上不存在的信息（T09）。

#### Scenario: Card without website
- **WHEN** 名片图像上没有网址
- **THEN** website 字段保持为空，且不得被补入任何默认值

### Requirement: Deterministic display helpers
名片 SHALL 提供确定性展示字段：displayName（姓名优先、公司次之、否则占位）、summaryLine（职位 · 公司）、isEmpty（无有效内容判定）。

#### Scenario: Display name fallback
- **WHEN** 名片没有姓名但有公司
- **THEN** displayName 返回公司名

### Requirement: Field validation
系统 SHALL 提供 email、phone、website 的确定性校验：空值合法，非空值必须符合对应格式（T09 红线：格式不合法不得当作有效字段）。

#### Scenario: Valid and invalid values
- **WHEN** 校验合法邮箱/电话/网址与非法值
- **THEN** 合法值通过、非法值失败、空值通过

### Requirement: Codable persistence contract
BusinessCard SHALL 遵循 Codable，字段可完整编码与还原，作为 Feature 9 持久化的编码契约。

#### Scenario: Round trip
- **WHEN** 编码再解码一张名片
- **THEN** 所有字段与原值一致，包括 id 与 createdAt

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

### Requirement: ExtractedField intermediate model
系统 SHALL 用 ExtractedField（字段键/值/来源行/置信度/needsReview）与 FieldExtractionResult（字段列表/组装 BusinessCard/unmatchedLines/warnings）表示「结构化字段」中间态；两者 SHALL 遵循 Codable 与 Sendable。

#### Scenario: Review flags encoded
- **WHEN** 编码再解码一个 FieldExtractionResult
- **THEN** needsReview、来源行、置信度与警告全部一致
