# Structured Extraction Specification

## Purpose
规定结构化字段提取层（Feature 5 / T08–T10）：确定性分类、不臆造字段、多号码拆分、复核标记与短语纠错词典。

## Requirements

### Requirement: Deterministic line classification
系统 SHALL 按固定顺序对每一行文本执行确定性分类：标签剥离（姓名/公司/职位/部门/手机/电话/传真/邮箱/网址/地址/备注及英文对应）→ 值形态（邮箱/网址/电话号码分桶）→ 语义关键词（职位词表/地址特征/部门后缀/**公司后缀优先于职位词表**/人名形态）；输入同则输出同，不得依赖系统时钟或随机性。

#### Scenario: Labeled line
- **WHEN** 行以「手机 +86-138-0000-1234」等标签开头
- **THEN** 该行值归入对应字段（mobile），标签与分隔符（冒号/空格/无分隔符）均被剥离

#### Scenario: Unlabeled value shape
- **WHEN** 无标签行形如邮箱、网址或电话号码
- **THEN** 按值形态归入 email/website/mobile/phone

#### Scenario: Company name ending with a title-like word
- **WHEN** 无标签行为「Summit Financial」
- **THEN** 归入 company（公司后缀优先），不得归入 jobTitle

#### Scenario: Job title containing the same word
- **WHEN** 无标签行为「Financial Advisor」
- **THEN** 归入 jobTitle（以职位词表命中且不以公司后缀结尾），不得归入 company

#### Scenario: Unclassifiable line
- **WHEN** 行无法按上述任一规则归类
- **THEN** 进入 unmatchedLines，不占用任何字段（T09）

### Requirement: No invention of missing fields (T09)
凡无法可靠确定的字段 SHALL 保持为空；提取层在任何情况下都不得推断、猜测或编造名片图像中不存在的字段值。

#### Scenario: Missing website
- **WHEN** 名片未出现网址
- **THEN** website 字段为空字符串，且不产生任何占位值

### Requirement: Multiple phones split (T10)
同一名片上的手机、电话与传真 SHALL 分别归入 mobile/phone/fax，互不覆盖；同类号码出现第二个时 SHALL 落入 `mobile2` / `phone2`（第三条及以后丢弃，保持确定性），不得静默丢弃第二条。

#### Scenario: Mobile, office and fax on one card
- **WHEN** 一行「手机 +86-138-0000-6666」、一行「电话 027-8888-1234」、一行「传真 027-8888-1235」
- **THEN** mobile/phone/fax 分别取三值，任何一者都不被另一者覆盖

#### Scenario: Two mobiles on one card
- **WHEN** 名片上有「手机 +86-138-0000-1111」与「手机 +86-139-0000-2222」两行
- **THEN** mobile 为第一个号码、mobile2 为第二个号码，两者均被保留

#### Scenario: Third mobile ignored
- **WHEN** 名片上有三个手机号
- **THEN** 前两个进入 mobile / mobile2，第三个不写入任何字段（无第三个槽位）

### Requirement: Provenance and review flags
每提取字段 SHALL 携带来源行文本与行置信度；当置信度低于 0.5 或发生词典纠错时，该字段 SHALL 标记 needsReview，供确认页高亮（T11）。阈值依据：46 卡数据集平均行置信度约 0.65，0.7 阈值会使全部卡片被标记而失去区分度。

#### Scenario: Low-confidence field
- **WHEN** 某字段来源行置信度低于 0.5
- **THEN** 该字段 needsReview 为真且保留来源行与置信度

#### Scenario: Mid-confidence field not blocked
- **WHEN** 字段来源行置信度为 0.6 且未发生词典纠错
- **THEN** 该字段 needsReview 为假（不被无差别标记）

#### Scenario: Corrected field always flagged
- **WHEN** 字段发生过词典纠错，即使置信度为 0.95
- **THEN** 该字段 needsReview 为真，纠错不被静默吞掉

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
