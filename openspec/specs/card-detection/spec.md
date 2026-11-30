# Card Detection Specification

## Purpose
规定名片区域检测与透视矫正（Feature 3）：用 VNDetectRectanglesRequest 返回归一化角点并做透视矫正，检测遗漏时保留原图继续 OCR 并标注未检出区域，不阻断管线。

## Requirements

### Requirement: Card region detection
系统 SHALL 用 VNDetectRectanglesRequest 检测图像中的名片四边形区域，返回归一化角点（原点左下）。检测参数 SHALL 为 `minimumSize = 0.15`、`minimumAspectRatio = 0.3`、`maximumAspectRatio = 3.0`、`minimumConfidence = 0.8`、`maximumObservations = 1`，使铺满画面与竖版名片不被尺寸/长宽比阈值拒绝。
系统 SHALL 仅接受「置信度 ≥ 0.8 且四边形归一化面积（shoelace/图像面积）≥ 0.2」的候选框；不满足时按未检出处理并回退整图 OCR，以免把局部文字块当作名片裁剪（回归：OCR 召回 88.32%→15.81%）。

#### Scenario: Detect largest card
- **WHEN** 图像中只有一张名片
- **THEN** 检测返回该名片区域；无满足长宽比/尺寸阈值的区域时返回缺失而非崩溃

#### Scenario: Card fills most of the frame
- **WHEN** 名片占据画面绝大部分（小边尺寸占比 ≥ 0.15）
- **THEN** 检测仍返回该名片区域，不因尺寸阈值过高被拒

#### Scenario: Portrait-oriented card
- **WHEN** 名片在画面中为竖版（长宽比约 0.3–0.6）
- **THEN** 检测返回该区域，不因长宽比下限被拒

#### Scenario: Text block is not a card
- **WHEN** Vision 给出的候选框面积不足图像 20%（如局部文字块）或置信度低于 0.8
- **THEN** 该候选被拒绝，检测返回缺失，管线回退为整图 OCR

#### Scenario: Low-confidence large quad is rejected
- **WHEN** 候选框覆盖 ≥ 20% 面积但置信度为 0.79
- **THEN** 仍按未检出处理

### Requirement: Perspective correction
系统 SHALL 对检测到的区域执行透视矫正（CIPerspectiveCorrection），输出轴对齐矩形图像，供 OCR 使用。

#### Scenario: Skewed card corrected
- **WHEN** 名片在画面中倾斜（旋转/透视）
- **THEN** 矫正后的图像名片主体恢复轴对齐

### Requirement: Detection miss does not block pipeline
检测失败时 SHALL 保留原图继续 OCR，并在结果中标记未检出区域，供人工介入与误差分析（T06）。

#### Scenario: No region found
- **WHEN** 未检测到名片区域
- **THEN** 管线以原图继续 OCR，结果页标注「未检测到名片区域」

### Requirement: Manual quad default is near full frame
手动框选/调整页在未提供初始四角时 SHALL 以近全图默认框（内缩 2%，四角约 0.02/0.98）为起点，而非 10% 内缩；提供初始四角时 SHALL 原样采用。

#### Scenario: No initial quad
- **WHEN** 以 `initialQuad == nil` 打开四角调整页
- **THEN** 默认框几乎贴合整幅图像（每边内缩 2%），用户可直接微调

#### Scenario: Initial quad preserved
- **WHEN** 以检测到的四边形作为 `initialQuad` 打开调整页
- **THEN** 初始框与传入四角一致，不被默认值覆盖
