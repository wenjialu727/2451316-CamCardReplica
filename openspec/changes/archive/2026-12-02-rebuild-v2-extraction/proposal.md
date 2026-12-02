# Proposal: Rebuild v2 Extraction

## Why
R4 之后 OCR 已经可用，但抽取层仍是 580 行单文件：规则无法单独测试，字段没有可机器校验的来源，评估器也无法证明「没有虚构」。R5 拆分规则并给每个值补溯源，把 T08 / T09 / T10 变成可验证的不变量。

## What Changes
- 新增 `Sources/CardCore/Extraction/`：`ExtractionTypes.swift`、`Normalization.swift`、`ExtractionRules.swift`、`FieldExtractor.swift`，删除旧的单文件实现。
- `ExtractedField` 由 `ExtractedValue` 取代：新增 `rawLine`、`sourceLineIndex`、`corrected`，保留 `needsReview`；`FieldExtractionResult` 新增 `untraceable`。
- 固定规则顺序：标签 → email → website → phone → 公司后缀 → 职位 → 地址 → 部门 → 公司 → 人名 → logo 噪声。
- 写入前做溯源检查：`corrected == false` 且值不在原始行中 → 丢弃并记入 `untraceable` + warning。
- 评估器新增顶层 `fabricated` / `fabricatedCards`；`scripts/ci.py metrics` 打印并在 `--check` 时要求为 0。
- 新增 4 个单测文件（规则 / 溯源 / 多号码 / 无虚构）。

## Capabilities
- **Modified Capabilities**: `structured-extraction`

## Impact
- 召回口径、`normalize`、GT 比较、数据集、OCR、UI 全部不变；`recall(extracted)` 不得低于 0.9038。
- 新类型均为 `public`，供确认页（R6）直接使用。

## Out of Scope
- 人工确认页与保存（R6）、联系人导出（R7）。
