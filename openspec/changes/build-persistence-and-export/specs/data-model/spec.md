# Data Model Specification (Delta)

## Purpose
MODIFIED 增量契约：明确 `BusinessCard` 的持久化编码契约与图片文件名引用语义（Feature 9 / T18 地基）。

## MODIFIED Requirements

### Requirement: BusinessCard record
系统 SHALL 以结构化 BusinessCard 记录保存名片，包含 id、name、company、jobTitle、department、mobile、phone、fax、email、website、address、tags、notes、originalImageFileName、processedImageFileName、createdAt；其中 originalImageFileName / processedImageFileName 为 `images/` 目录下已落盘图片的文件名引用（可为 nil，nil 表示无图）。

#### Scenario: Record creation
- **WHEN** 创建一张名片记录
- **THEN** 生成唯一 id 与 createdAt，其余字段默认为空，图片文件名引用为 nil

#### Scenario: Card with persisted images
- **WHEN** 保存一张已落盘原图与矫正图的名片
- **THEN** 两个图片文件名引用被保留，重启后仍指向同一文件

### Requirement: Codable persistence contract
BusinessCard 及其数组 SHALL 遵循 Codable，字段可完整编码与还原，作为 Feature 9 持久化的编码契约。

#### Scenario: Round trip
- **WHEN** 编码再解码一张名片（或名片数组）
- **THEN** 所有字段与原值一致，包括 id、createdAt、tags 与图片文件名引用
