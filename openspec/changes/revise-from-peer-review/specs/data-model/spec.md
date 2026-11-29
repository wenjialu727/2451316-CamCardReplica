# Data Model Specification (Delta)

## Purpose
MODIFIED 增量契约：为双手机号名片补两个电话槽位，并保证旧持久化文件可继续解码（评审一2 / 评审二 R05 兜底）。

## MODIFIED Requirements

### Requirement: BusinessCard record
系统 SHALL 以结构化 BusinessCard 记录保存名片，包含 id、name、company、jobTitle、department、mobile、mobile2、phone、phone2、fax、email、email2、website、address、tags、notes、originalImageFileName、processedImageFileName、createdAt。`mobile2` / `phone2` 为第二个同类电话号码槽位，语义与 `email2` 完全一致（可空、参与空态判定与搜索，不参与展示回退）。

#### Scenario: Record creation
- **WHEN** 创建一张名片记录
- **THEN** 生成唯一 id 与 createdAt，其余字段默认为空，`mobile2` / `phone2` 为空字符串

#### Scenario: Two mobile numbers on one card
- **WHEN** 一张名片上有两个手机号
- **THEN** 第一个存入 mobile、第二个存入 mobile2，两者均保留且不被对方覆盖

#### Scenario: Card with only one phone number
- **WHEN** 名片只有一个手机号
- **THEN** mobile 有值、mobile2 为空字符串，不复制或推断第二个号码

### Requirement: Codable persistence contract
BusinessCard SHALL 遵循 Codable，字段可完整编码与还原；新增 `mobile2` / `phone2` 后，缺少这两个键的旧 JSON SHALL 仍可解码（缺省为空字符串），不得因结构升级导致历史数据丢失。

#### Scenario: Round trip
- **WHEN** 编码再解码一张名片（或名片数组）
- **THEN** 所有字段与原值一致，包括 id、createdAt、tags、`mobile2` / `phone2` 与图片文件名引用

#### Scenario: Legacy JSON without new slots
- **WHEN** 解码一份不含 `mobile2` / `phone2` 键的旧 `cards.json`
- **THEN** 解码成功，两个字段为空字符串，其余字段不变
