# Data Model Specification (Delta)

## Purpose
ADDED 增量契约：名片数据模型。

## ADDED Requirements
### Requirement: BusinessCard record
系统 SHALL 以结构化 BusinessCard 记录保存名片，包含 id、name、company、jobTitle、mobile、phone、email、website、address、tags、notes、originalImageFileName、processedImageFileName、createdAt。

#### Scenario: Record creation
- **WHEN** 创建一张名片记录
- **THEN** 生成唯一 id 与 createdAt，其余字段默认为空

### Requirement: Missing fields are allowed
所有字段 SHALL 允许为空；保存与显示不得自动填充空字段，不得编造名片上不存在的信息（T09）。

#### Scenario: Card without website
- **WHEN** 名片图像上没有网址
- **THEN** website 字段保持为空，且不得被补入任何默认值

### Requirement: Deterministic display helpers
名片 SHALL 提供确定性展示字段：displayName（姓名优先、公司次之、否则占位）、summaryLine（职位 · 公司）、isEmpty。

#### Scenario: Display name fallback
- **WHEN** 名片没有姓名但有公司
- **THEN** displayName 返回公司名

### Requirement: Field validation
系统 SHALL 提供 email、phone、website 的确定性校验：空值合法，非空值必须符合对应格式（T09 红线）。

#### Scenario: Valid and invalid values
- **WHEN** 校验合法与非法值
- **THEN** 合法值通过、非法值失败、空值通过

### Requirement: Codable persistence contract
BusinessCard SHALL 遵循 Codable，作为 Feature 9 持久化的编码契约。

#### Scenario: Round trip
- **WHEN** 编码再解码一张名片
- **THEN** 所有字段与原值一致，包括 id 与 createdAt
