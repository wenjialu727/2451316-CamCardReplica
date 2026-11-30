# OCR Specification

## Purpose
规定名片文本识别（Feature 4 / T07）：Vision 识别参数、行级原始中间态与空结果呈现。

## Requirements

### Requirement: Text recognition with Vision
系统 SHALL 用 VNRecognizeTextRequest 识别矫正后名片图像的文本，语言 zh-Hans + en-US，识别级别 accurate，usesLanguageCorrection = false（Apple 文档：Vision 不支持中文语言校正）。

#### Scenario: Chinese and English lines
- **WHEN** 名片包含中英文混合文本
- **THEN** 行级结果按阅读顺序输出，含文本、置信度与归一化框

### Requirement: Raw intermediate state preserved
OCR SHALL 保留行级原始输出（OcrResult），不得在识别层做字段归类或纠错；专有名词纠错由 W4 字段提取层以规则/词典承担。方向纠正只改变输入图像方向，不改变 OcrResult 的结构与语义。

#### Scenario: Output feeds W4 extractor
- **WHEN** 识别完成
- **THEN** OcrResult 可供 W4 字段提取器消费，且源图文件名可追溯

#### Scenario: Rotation does not alter schema
- **WHEN** 方向投票采用非 0° 方向
- **THEN** 输出的 OcrResult 仍为行级文本 + 置信度 + 归一化框，结构与 0° 一致

### Requirement: Empty result is explicit
未识别到文本时 SHALL 返回空 OcrResult 并在结果页明确提示，不得静默跳过。

#### Scenario: Blank or garbled card
- **WHEN** 矫正后图像无有效文本
- **THEN** 结果页显示「未识别到文本」

### Requirement: Automatic orientation correction
系统 SHALL 在四边形裁剪后的图像上自动判定方向：对 0°/90°/180°/270° 四个方向分别 OCR（识别参数完全一致），取平均行置信度最高的方向作为采用方向；当 0° 的平均行置信度 ≥ 0.6 时 SHALL 直接采用 0°，不再尝试其余方向（快速路径）。

#### Scenario: Upright card takes fast path
- **WHEN** 裁剪后图像 0° 方向的平均行置信度 ≥ 0.6
- **THEN** 直接采用 0° 结果，不执行其余三个方向的识别

#### Scenario: Rotated 90 degrees card corrected
- **WHEN** 名片在图像中旋转 90°（如数据集 C45）且 0° 平均行置信度 < 0.6
- **THEN** 采用平均置信度最高的方向（90°），后续提取基于旋转后的文本行，字段可正确归类

#### Scenario: Rotation marker visible
- **WHEN** 管线对某张图采用了非 0° 方向
- **THEN** 结果携带采用的方向，确认页显示「已自动旋转」标记

#### Scenario: Orientation confidences are observable
- **WHEN** 管线完成方向判定
- **THEN** 结果携带四个方向实测的平均行置信度 `orientationConfidences`（快速路径只记录 0° 实测值），评估器逐卡写入报告，便于下一轮 CI 直接核对

#### Scenario: Rotation failure is loud
- **WHEN** 旋转某方向时无法生成位图（渲染失败）
- **THEN** 该方向按「未测得」跳过，绝不以原图冒充旋转结果；四方向全部失败时采用 0° 且置信度证据可见

#### Scenario: Deterministic output
- **WHEN** 同一张图像多次走方向投票
- **THEN** 采用方向一致；平均置信度相近时按 0→90→180→270 的固定顺序取先者，不依赖随机性
