# Proposal: Build Capture & OCR (Features 2-4)

## Why

Homework1 六周计划中 W3 的任务是打通「名片数字化」的概率性主干：相册导入/拍摄进入识别工作流，名片区域检测与透视矫正，OCR 文本识别并保留原始中间态（T05/T06/T07）。本变更在已冻结的 W1/W2 规格与骨架之上，交付 Vision 管线（引擎决策已锁定：iOS Vision 主选、ML Kit 备选对照），使扫描工作流端到端可运行，为 W4 字段提取提供真实输入与误差分析素材。

## What Changes

- **card-capture**（新能力）：相册导入真实可用（PhotosPicker → 图片解码），拍摄入口保留（真机接入点，模拟器提示）。
- **card-detection**（新能力）：VNDetectRectanglesRequest 检测名片区域（最大四边形），CIPerspectiveCorrection 透视矫正；检测失败不阻断流程并记录。
- **ocr**（新能力）：VNRecognizeTextRequest（zh-Hans + en-US，accurate，禁语言校正）产出 OcrResult 行级中间态（文本/置信度/归一化框）。
- **data-model**（修改）：新增 OcrResult / OcrResult.Line / OcrResult.NormalizedRect 中间态模型（Codable/Sendable，进 CardCore，可单测）。

## Capabilities

- **New Capabilities**: `card-capture`、`card-detection`、`ocr`
- **Modified Capabilities**: `data-model`（新增 OcrResult）

## Impact

- Vision 为系统内置框架：零第三方依赖、完全离线、确定性可复现，符合黑盒复刻与交付约束。
- Apple 文档明确 Vision 中文不支持 language correction / customWords → `usesLanguageCorrection = false`，专有名词纠错移交 W4 字段提取层（规则/词典）。
- 数据集 v2 扩充至 40 张（新增旋转/低照度/英文竖版/双语竖版/最简缺字段）供实测；字段级准确率结果回填验证报告 §4。
- 相机拍摄需真机（模拟器无相机）；相册导入在模拟器可完整验证。

## Out of Scope

- 结构化字段提取（name/company/jobTitle/... ）与置信度判定（W4）
- 人工校验与保存闭环（W4/W5）
- OCR 结果持久化（W5）
- 拍摄界面（AVCaptureSession 取景框/自动快门）（W3 真机 pass）
