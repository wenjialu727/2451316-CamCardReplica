# Data Model Specification (Delta)

## Purpose
ADDED 增量契约：BusinessCard 字段集合补全（department/fax）与 W4 字段提取中间态模型。

## ADDED Requirements
### Requirement: BusinessCard department and fax fields
BusinessCard SHALL 包含 department（jobTitle 之后）与 fax（phone 之后）两个 String 字段，纳入 isEmpty 判定与搜索字段集合；成员初始化器按声明顺序传参。

#### Scenario: Card with department and fax
- **WHEN** 构造一张含部门与传真的名片
- **THEN** department 与 fax 被正确保存并可通过搜索命中

### Requirement: ExtractedField intermediate model
系统 SHALL 用 ExtractedField（字段键/值/来源行/置信度/needsReview）与 FieldExtractionResult（字段列表/组装 BusinessCard/unmatchedLines/warnings）表示「结构化字段」中间态；两者 SHALL 遵循 Codable 与 Sendable。

#### Scenario: Review flags encoded
- **WHEN** 编码再解码一个 FieldExtractionResult
- **THEN** needsReview、来源行、置信度与警告全部一致
