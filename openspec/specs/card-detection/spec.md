# Card Detection Specification

## Purpose
规定名片区域检测与透视矫正（Feature 3）：用 VNDetectRectanglesRequest 返回归一化角点并做透视矫正，检测遗漏时保留原图继续 OCR 并标注未检出区域，不阻断管线。

## Requirements

### Requirement: Card region detection
系统 SHALL 用 VNDetectRectanglesRequest 检测图像中的名片四边形区域，返回归一化角点（原点左下）。检测参数 SHALL 为 `minimumSize = 0.15`、`minimumAspectRatio = 0.3`、`maximumAspectRatio = 3.0`、`minimumConfidence = 0.8`、`maximumObservations = 1`，使铺满画面与竖版名片不被尺寸/长宽比阈值拒绝。
系统 SHALL 仅接受「置信度 ≥ 0.8 且四边形归一化面积（shoelace/图像面积）≥ 0.2」的候选框；不满足时按未检出处理并回退整图 OCR，以免把局部文字块当作名片裁剪（回归：OCR 召回 88.32%→15.81%）。
系统 SHALL 在 OCR 前对矫正图执行方向检测：对 0°/90°/180°/270° 四个候选各旋转一次并识别，以「前 3 行平均置信度」为分数；只有最高分比 0° 至少高 `0.10` 时才采用该方向，否则保留 0°。方向检测 SHALL NOT 使用图像几何宽高比或 fieldHits 计数作为判据。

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

#### Scenario: Rotated card is detected at 90 degrees
- **WHEN** 90° 候选的前 3 行平均置信度比 0° 至少高 0.10
- **THEN** 方向检测返回 90°，扫描流程按 90° 旋转后再 OCR

#### Scenario: Ambiguous orientation keeps 0 degrees
- **WHEN** 最高候选仅比 0° 高 0.05（低于 0.10 阈值）
- **THEN** 方向检测返回 0°，图像不旋转

#### Scenario: Detection failure falls back to 0 degrees
- **WHEN** 方向检测抛错或旋转失败
- **THEN** 扫描流程按 0° 继续，不中断

### Requirement: Perspective correction
系统 SHALL 对检测到的区域执行透视矫正（CIPerspectiveCorrection），输出轴对齐矩形图像，供 OCR 使用。

#### Scenario: Skewed card corrected
- **WHEN** 名片在画面中倾斜（旋转/透视）
- **THEN** 矫正后的图像名片主体恢复轴对齐

### Requirement: Detection miss does not block pipeline
检测失败时 SHALL 保留原图继续 OCR，并在结果中标记未检出区域，供人工介入与误差分析（T06）。图像草稿页 SHALL 在未检出时显式标注「未检测到名片区域」，并提供「继续用整图」与「手动框选」两条路径。

#### Scenario: No region found
- **WHEN** 未检测到名片区域
- **THEN** 管线以原图继续 OCR，结果页标注「未检测到名片区域」

#### Scenario: Draft screen marks the miss
- **WHEN** 草稿页检测返回缺失
- **THEN** 不绘制四边形线框，展示「未检测到名片区域」并允许「继续用整图」

### Requirement: Manual quad default is near full frame
手动框选/调整页在未提供初始四角时 SHALL 以近全图默认框（内缩 2%，四角约 0.02/0.98）为起点，而非 10% 内缩；提供初始四角时 SHALL 原样采用。

#### Scenario: No initial quad
- **WHEN** 以 `initialQuad == nil` 打开四角调整页
- **THEN** 默认框几乎贴合整幅图像（每边内缩 2%），用户可直接微调

#### Scenario: Initial quad preserved
- **WHEN** 以检测到的四边形作为 `initialQuad` 打开调整页
- **THEN** 初始框与传入四角一致，不被默认值覆盖

### Requirement: Quad adjustment entry
检测到四边形后，系统 SHALL 允许用户进入四角调整页手动微调；未提供初始四角时以近全图默认框（内缩 2%）为起点。取消 SHALL 保留原有四边形，确认 SHALL 以新四边形产出透视矫正图。

#### Scenario: Adjust corners from the draft
- **WHEN** 草稿页展示检测到的四边形，用户点击「调整四角」
- **THEN** 进入调整页并显示四个可拖动手柄，初始框与检测结果一致

#### Scenario: Cancel keeps the previous quad
- **WHEN** 用户在调整页点击「取消」
- **THEN** 返回草稿页，四边形与进入前一致，不触发重新检测

#### Scenario: Confirm produces the corrected image
- **WHEN** 用户在调整页点击「确认」或草稿页点击「确认矫正」
- **THEN** 以当前四边形产出透视矫正图并进入矫正结果页
