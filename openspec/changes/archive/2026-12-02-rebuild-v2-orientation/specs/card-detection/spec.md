# Card Detection Specification (Delta)

## Purpose
R8.2 增量：在区域检测与透视矫正之后、OCR 之前补真实方向检测，并让确认页的「已自动旋转」标记由检测角度驱动。

## MODIFIED Requirements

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
