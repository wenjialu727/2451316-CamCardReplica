# Structured Extraction Specification (Delta)

## Purpose
ADDED 增量契约：Feature 5 的结构化字段提取层（T08/T09/T10），把 W3 的 OcrResult 行级输出转换为可校验、可追溯的 BusinessCard 字段。

## ADDED Requirements
### Requirement: Deterministic line classification
系统 SHALL 按固定顺序对每一行文本执行确定性分类：标签剥离（姓名/公司/职位/部门/手机/电话/传真/邮箱/网址/地址/备注及英文对应）→ 值形态（邮箱/网址/电话号码分桶）→ 语义关键词（职位词表/地址特征/部门后缀/公司后缀/人名形态）；输入同则输出同，不得依赖系统时钟或随机性。

#### Scenario: Labeled line
- **WHEN** 行以「手机 +86-138-0000-1234」等标签开头
- **THEN** 该行值归入对应字段（mobile），标签与分隔符（冒号/空格/无分隔符）均被剥离

#### Scenario: Unlabeled value shape
- **WHEN** 无标签行形如邮箱、网址或电话号码
- **THEN** 按值形态归入 email/website/mobile/phone

#### Scenario: Unclassifiable line
- **WHEN** 行无法按上述任一规则归类
- **THEN** 进入 unmatchedLines，不占用任何字段（T09）

### Requirement: No invention of missing fields (T09)
凡无法可靠确定的字段 SHALL 保持为空；提取层在任何情况下都不得推断、猜测或编造名片图像中不存在的字段值。

#### Scenario: Missing website
- **WHEN** 名片未出现网址
- **THEN** website 字段为空字符串，且不产生任何占位值

### Requirement: Multiple phones split (T10)
同一名片上的手机、电话与传真 SHALL 分别归入 mobile/phone/fax，互不覆盖；手机/电话/传真的判定依据为标签，无标签时按号码形态分桶。

#### Scenario: Mobile, office and fax on one card
- **WHEN** 一行「手机 +86-138-0000-6666」、一行「电话 027-8888-1234」、一行「传真 027-8888-1235」
- **THEN** mobile/phone/fax 分别取三值，任何一者都不被另一者覆盖

### Requirement: Provenance and review flags
每提取字段 SHALL 携带来源行文本与行置信度；当置信度低于 0.7 或发生词典纠错时，该字段 SHALL 标记 needsReview，供确认页高亮（T11）。

#### Scenario: Low-confidence field
- **WHEN** 某字段来源行置信度低于 0.7
- **THEN** 该字段 needsReview 为真且保留来源行与置信度

### Requirement: Phrase-level OCR correction dictionary
提取层 SHALL 维护可审计的短语级纠错词典（基于 W3 实测错误清单：技术总脂→技术总监、世纪大首→世纪大道、Saran Jonnson→Sarah Johnson 等），仅替换完整短语、不做全局字符替换；每次修正 SHALL 写入 warnings 并置对应字段 needsReview。

#### Scenario: Known confusion corrected
- **WHEN** 行含「技术总脂」
- **THEN** jobTitle 提取为「技术总监」，warnings 记录「词典纠错：技术总脂 → 技术总监」，该字段 needsReview 为真

### Requirement: Intermediate state contract
提取层 SHALL 产出 FieldExtractionResult（结构化字段 + 来源行/置信度 + unmatchedLines + warnings），作为 spec 5.5 的「原始 OCR → 结构化字段」中间态；OcrResult 本身不得被修改。

#### Scenario: Round trip
- **WHEN** 编码再解码一个 FieldExtractionResult
- **THEN** 字段、来源行、置信度、未归类行与警告全部一致
