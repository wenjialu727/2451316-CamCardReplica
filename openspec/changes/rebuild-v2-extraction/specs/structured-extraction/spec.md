# Structured Extraction Specification (Delta)

## Purpose
R5 增量契约：抽取规则可单独测试，每个字段带 OCR 行号溯源，不可溯源值必须丢弃并记录，缺字段不补默认值，多号码独立槽位，评估器输出 fabricated = 0。

## ADDED Requirements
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
