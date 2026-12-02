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

### Requirement: Extraction rules are individually testable
分类逻辑 SHALL 拆成实现 `ExtractionRule` 的独立规则，并以固定顺序注册；首个命中即停。规则顺序 SHALL 保证公司后缀先于职位词表、标签与值形状先于语义关键词。

#### Scenario: Company suffix beats job title
- **WHEN** 行文本为 "Summit Financial"
- **THEN** 由公司后缀规则判为公司；"Financial Advisor" 不含公司后缀，仍由职位规则判定

#### Scenario: Rule order is observable
- **WHEN** 读取抽取器的规则顺序
- **THEN** 依次为标签、email、website、phone、公司后缀、职位、地址、部门、公司、人名、logo 噪声

### Requirement: Every extracted value carries OCR line provenance
每个写入的字段 SHALL 记录来源行下标（`OcrResult.lines` 的原始下标，空行不重新编号）、原始行文本、置信度与是否经过词典纠错。

#### Scenario: Index points at the original line
- **WHEN** 首个 OCR 行为空、第二行为公司名
- **THEN** 该公司的 `sourceLineIndex` 为 1，且 `lines[1].text` 等于原始行

#### Scenario: Correction keeps the raw line
- **WHEN** 原始行为「技术总脂」并被纠错为「技术总监」
- **THEN** 字段文本为「技术总监」，`rawLine` 仍为「技术总脂」，`corrected` 为真

### Requirement: Untraceable values are dropped and recorded
未经过纠错、且值无法在原始行中找到的字段 SHALL NOT 写入；该值 SHALL 记入 `untraceable` 并追加 warning，组装出的名片对应字段保持为空。

#### Scenario: Fabricated value is rejected
- **WHEN** 某规则返回一个原始行中不存在的值
- **THEN** 该字段不写入，`untraceable` 含该值，名片对应字段为空串

### Requirement: Missing fields are never filled with defaults
名片上没有的字段 SHALL 保持为空，不得用占位值、猜测值或上一张卡的值补齐。

#### Scenario: Card without website or email
- **WHEN** OCR 行中不含网址与邮箱
- **THEN** 组装名片的 website 与 email 均为空串，其余字段不受影响

### Requirement: Phone variants occupy independent slots
手机、手机2、电话、电话2、传真 SHALL 使用独立槽位互不覆盖；同类第三个值 SHALL 被丢弃并记 warning。

#### Scenario: Two mobiles then a third
- **WHEN** 出现三个手机号
- **THEN** 前两个分别写入 mobile 与 mobile2，第三个被丢弃并产生「第三个值」warning

#### Scenario: Fax does not overwrite phone
- **WHEN** 同时出现「电话」与「传真」两行
- **THEN** 电话写入 phone、传真写入 fax

### Requirement: Evaluator reports zero fabricated fields
数据集评估器 SHALL 输出顶层 `fabricated` 与 `fabricatedCards`；CI 指标脚本 SHALL 在 `fabricated > 0` 时判定检查失败。

#### Scenario: Clean run
- **WHEN** 全部字段均可溯源或来自词典纠错
- **THEN** 报告 `fabricated` 为 0，`fabricatedCards` 为空，`metrics --check` 通过
