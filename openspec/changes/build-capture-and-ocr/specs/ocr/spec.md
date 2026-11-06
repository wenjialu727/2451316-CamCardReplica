# OCR Specification (Delta)

## Purpose
ADDED 能力：名片文本识别并保留原始中间态（Feature 4 / T07）。

## ADDED Requirements
### Requirement: Text recognition with Vision
系统 SHALL 用 VNRecognizeTextRequest 识别矫正后名片图像的文本，语言 zh-Hans + en-US，识别级别 accurate，usesLanguageCorrection = false（Apple 文档：Vision 不支持中文语言校正）。

#### Scenario: Chinese and English lines
- **WHEN** 名片包含中英文混合文本
- **THEN** 行级结果按阅读顺序输出，含文本、置信度与归一化框

### Requirement: Raw intermediate state preserved
OCR SHALL 保留行级原始输出（OcrResult），不得在识别层做字段归类或纠错；专有名词纠错由 W4 字段提取层以规则/词典承担。

#### Scenario: Output feeds W4 extractor
- **WHEN** 识别完成
- **THEN** OcrResult 可供 W4 字段提取器消费，且源图文件名可追溯

### Requirement: Empty result is explicit
未识别到文本时 SHALL 返回空 OcrResult 并在结果页明确提示，不得静默跳过。

#### Scenario: Blank or garbled card
- **WHEN** 矫正后图像无有效文本
- **THEN** 结果页显示「未识别到文本」
