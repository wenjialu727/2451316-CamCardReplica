# Proposal: Field Extraction & Confirmation (Features 5-6)

## Why

W3 已交付 Vision 管线（检测/矫正/OCR）与 40 张数据集实测（OCR-only 总体字段召回 89.6%）。W4 的目标是把「名片数字化」的最后一公里打通：将 OCR 行级输出分类为结构化字段（Feature 5，T08/T09/T10），并在写入名片夹前提供人工校验确认页（Feature 6，T11）。OCR 的固有误差（形近字误识、噪声前缀、标签粘连）交由提取层的词典与规则兜底，且任何修正必须可见可审（needsReview），绝不静默改值、绝不编造缺失字段。

## What Changes

- **structured-extraction**（新能力）：CardFieldExtractor 将 OcrResult 行文本按「标签 → 值形态 → 语义关键词」确定性分类为 name/company/jobTitle/department/mobile/phone/fax/email/website/address/notes；每字段保留来源行与置信度中间态；多电话按 mobile/phone/fax 分桶不覆盖；无法可靠归类的行进入 unmatchedLines，字段保持为空（T09 红线）；短语级词典修正 OCR 形近字（技术总脂→技术总监、Saran Jonnson→Sarah Johnson 等），每次修正记 warning 并置 needsReview。
- **confirmation**（新能力）：识别流程由「识别→结果页」改为「识别→确认→保存」。ScanConfirmView 展示原图/矫正图、可折叠的原始 OCR 中间态、逐字段来源与置信度、待复核高亮；仅用户确认后才写入名片夹，取消即丢弃；空名片（无姓名且无公司）禁止保存。
- **data-model**（修改）：BusinessCard 增加 department（职位后）与 fax（电话后）两个字段（spec 5.5 字段集合补全）；新增 ExtractedField / FieldExtractionResult 中间态模型（Codable/Sendable，进 CardCore，可单测）。

## Capabilities

- **New Capabilities**: `structured-extraction`、`confirmation`
- **Modified Capabilities**: `data-model`（BusinessCard 扩展 + 提取中间态）

## Impact

- 提取层为纯 Swift 规则/词典实现：零依赖、确定性、可单测（T08/T09/T10 定向用例 + 40 张 GT 提取回归）。
- 评估器扩展为「OCR-only 与 提取后 双口径对比」，用同一 GT 与同一 normalize 匹配规则衡量提取层净提升；CI 持续跑。
- 专有名词纠错词典基于 W3 实测错误清单构建，属可审计白名单，不引入全局字符替换风险。
- 相机拍摄仍为唯一真机缺口（不影响本变更的模拟器可验证范围）。

## Out of Scope

- 名片重复检测/去重、分组（W5）
- OCR 结果与提取中间态的持久化归档（W5）
- 云端 OCR 与任何联网 API（黑盒复刻红线，维持 Vision 终锁）
