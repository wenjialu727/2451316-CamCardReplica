# Tasks: Field Extraction & Confirmation

## 1. Extend BusinessCard data model (department/fax)

- [x] BusinessCard 增加 department（jobTitle 后）与 fax（phone 后），含 init/empty/searchableFields。
- [x] TestSupport.card 与 MockCardFactory.makeCard 同步参数顺序（Swift memberwise 按声明序）。
- [x] CardDetailViewModel 增加 draftDepartment/draftFax（save/sync）；CardDetailView 只读区与编辑表单同步。
- [x] pbxproj 注册新文件（ScanConfirmView/ScanConfirmViewModel），verify_project.py 0 悬空。

## 2. CardFieldExtractor (structured-extraction)

- [x] 标签剥离、值形态（email/website/phone 分桶）、语义关键词（jobTitle/address/department/company/name）、Logo 消歧、噪声清洗。
- [x] 短语级词典纠错 + warnings + needsReview；email 空格归一、电话分隔符归一。
- [x] ExtractedField/FieldExtractionResult 中间态（Codable/Sendable）+ BusinessCard subscript(FieldKey)。

## 3. Extractor tests & dataset regression

- [x] T08/T09/T10 定向用例（中文/双语/英文/竖版/无标签/多电话/空 OCR/未归类）。
- [x] 词典纠错用例（技术总脂、Saran Jonnson、噪声前缀、email 空格、世纪大首）。
- [x] 40 张 GT 完美 OCR 回归：提取器自身逐字段 100% 还原（与 OCR 误差解耦）。
- [ ] CI：swift test 全绿（含新用例）→ 记录。

## 4. Confirmation page (confirmation)

- [x] ScanConfirmViewModel（草稿、canSave、save 成功才落库、ocr 中间态暴露）。
- [x] ScanConfirmView（缩略图、待复核高亮、来源行/置信度、原始 OCR 折叠、未归类行、保存/取消）。
- [x] ScanEntryView 流程改为「识别→确认→保存」；ScanResultView 文案更新。
- [ ] CI：模拟器 UI 测试补确认页路径（T11 保存→名片夹出现新卡）→ 记录。

## 5. Evaluator extension & OpenSpec change

- [x] CardDatasetEvaluator 双口径：summary.extraction（字段级召回 + 纠错数 + 复核卡数）+ perCard.extractionFields/extractionCard/needsReviewCount。
- [x] openspec/changes/build-field-extraction-and-confirm（proposal/design/tasks/specs delta）。
- [ ] openspec validate --all --strict（macOS runner 或本地 CLI）→ 记录。

## 6. CI verification & documentation

- [ ] 本地静态校验（verify_project.py/verify_dataset.py）→ push（push_via_api.py）→ CI 全绿。
- [ ] 回填 docs/验证报告.md §5（提取层结果对比表）、README、笔记（patch_note.py）。
- [ ] present_files 交付 W4 交付说明。
