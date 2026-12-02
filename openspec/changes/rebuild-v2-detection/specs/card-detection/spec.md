# Card Detection Specification (Delta)

## Purpose
MODIFIED 增量契约：R3 把检测结果接到草稿页（未检出可继续整图），并新增四角调整入口。

## MODIFIED Requirements
### Requirement: Detection miss does not block pipeline
检测失败时 SHALL 保留原图继续 OCR，并在结果中标记未检出区域，供人工介入与误差分析（T06）。图像草稿页 SHALL 在未检出时显式标注「未检测到名片区域」，并提供「继续用整图」与「手动框选」两条路径。

#### Scenario: No region found
- **WHEN** 未检测到名片区域
- **THEN** 管线以原图继续 OCR，结果页标注「未检测到名片区域」

#### Scenario: Draft screen marks the miss
- **WHEN** 草稿页检测返回缺失
- **THEN** 不绘制四边形线框，展示「未检测到名片区域」并允许「继续用整图」

## ADDED Requirements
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
