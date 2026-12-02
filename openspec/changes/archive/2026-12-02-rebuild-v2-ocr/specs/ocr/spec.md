# OCR Specification (Delta)

## Purpose
R4 增量契约：OCR 通过协议注入、保留原始行文本与行置信、词框使用归一化坐标，识别失败必须显式报错并可重试。

## ADDED Requirements
### Requirement: Injectable text recognition
文字识别 SHALL 通过 `TextRecognizing` 协议注入，视图不得直接持有 `CardVisionService`；生产实现调用既有的 `recognizeTextAsync(in:)`，测试实现返回确定性结果。

#### Scenario: Recognized lines reach the corrected screen
- **WHEN** 用户确认矫正且识别成功
- **THEN** 矫正页显示「矫正完成，已识别 N 行文字」并列出原始文本，N 等于识别行数

#### Scenario: Test injection is deterministic
- **WHEN** 以检测 stub 参数启动 UI 测试
- **THEN** 识别返回固定三行文本与固定置信度，不依赖 Vision

### Requirement: Raw OCR lines and confidences are preserved
系统 SHALL 保留每行原始文本、行置信度与归一化矩形，不得在识别层做字段猜测或文本改写；`recognizedText` SHALL 等于各行文本按行拼接。

#### Scenario: Lines stay raw
- **WHEN** 识别返回多行结果
- **THEN** 每行文本原样保留，`recognizedText` 与逐行文本按 `\n` 拼接一致

#### Scenario: Bounding boxes are normalized
- **WHEN** 读取任一行结果
- **THEN** 其矩形 x / y / width / height 均在 0…1 且宽高大于 0

### Requirement: OCR failure is explicit and retryable
识别失败 SHALL 显式暴露错误，不得静默返回空结果或崩溃；草稿页 SHALL 提供重试入口，重试复用已矫正图像而不重新检测。

#### Scenario: Failure shows retry
- **WHEN** 识别抛出错误
- **THEN** 草稿页显示「文字识别失败，可重试」并出现重试按钮，页面不崩溃

#### Scenario: Retry reuses the corrected image
- **WHEN** 用户在失败态点击重试
- **THEN** 直接对已矫正图像再次识别，不重新检测四边形
