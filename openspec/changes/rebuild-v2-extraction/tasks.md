# Tasks

## 1. 拆分与类型
- [x] 1.1 新增 `Extraction/ExtractionTypes.swift`（FieldKey / ExtractedValue / FieldExtractionResult + BusinessCard subscript）
- [x] 1.2 新增 `Extraction/Normalization.swift`（cleaned / applyCorrections / normalizeFieldValue / traceable）
- [x] 1.3 新增 `Extraction/ExtractionRules.swift`（协议 + 10 条规则 + 词表）
- [x] 1.4 新增 `Extraction/FieldExtractor.swift`（固定顺序 + slot / merge / assemble）
- [x] 1.5 删除 `Sources/CardCore/CardFieldExtractor.swift`，`ScanConfirmViewModel` 改用 `ExtractedValue`

## 2. 不变量
- [x] 2.1 溯源拦截：不可溯源值丢弃并记 `untraceable`
- [x] 2.2 `sourceLineIndex` 保留原始下标
- [x] 2.3 同类第三个值丢弃并记 warning

## 3. 评估器与脚本
- [x] 3.1 评估器输出顶层 `fabricated` / `fabricatedCards`
- [x] 3.2 `scripts/ci.py metrics` 打印 `fabricated`，`--check` 时要求为 0

## 4. 测试
- [x] 4.1 `ExtractionRuleTests`（逐规则 + 顺序 + 公司后缀优先）
- [x] 4.2 `FieldProvenanceTests`（行号回指 / 可溯源 / 纠错保留原文 / 不可溯源被丢弃）
- [x] 4.3 `MultiPhoneTests`（双槽 / 第三条丢弃 / fax 不覆盖 phone）
- [x] 4.4 `NoFabricationTests`（缺字段为空 / fabricated 为 0）

## 5. 工程与规格
- [x] 5.1 `project.pbxproj` 移除旧文件、登记 4 个新文件
- [x] 5.2 创建 `rebuild-v2-extraction` 变更并通过 `openspec validate`
