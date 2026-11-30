# Card Detection Specification

## Purpose
规定名片区域检测与透视矫正（Feature 3）：用 VNDetectRectanglesRequest 返回归一化角点并做透视矫正，检测遗漏时保留原图继续 OCR 并标注未检出区域，不阻断管线。

## Requirements
### Requirement: Card region detection
系统 SHALL 用 VNDetectRectanglesRequest 检测图像中的名片四边形区域，返回归一化角点（原点左下）。

#### Scenario: Detect largest card
- **WHEN** 图像中只有一张名片
- **THEN** 检测返回该名片区域；无满足长宽比/尺寸阈值的区域时返回缺失而非崩溃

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
