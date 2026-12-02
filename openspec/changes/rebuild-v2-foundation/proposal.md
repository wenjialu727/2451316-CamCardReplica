# Proposal: Rebuild v2 Foundation

## Why
v1 代码在单类型中堆积过多职责，规格与实现存在漂移。v2 按模块边界重写，R1 先建立可编译、可测试的骨架：模型、仓库协议与 JSON 实现、显式依赖注入、名片夹空态/列表/扫描入口/搜索入口。

## What Changes
- Sources/CardCore 拆分为 Model / Repository / Platform 三层。
- BusinessCard 保持 Codable schema 与现有 JSON 完全兼容。
- CardRepository 协议不变，JSONCardRepository 替代 JSONFileCardRepository，新增损坏文件备份行为。
- 新增 Clock 与 Identifier 协议及默认实现。
- AppDependencies 改为显式构造并注入依赖，无单例。
- iOS 新增 Features/CardList、Features/Scanner、Features/Search；扫描与搜索为占位页。
- UI 测试精简为 T01/T02；单元测试新增 RepositoryTests 与 CardListQueryTests。

## Capabilities
- **Modified Capabilities**: `app-shell`、`card-holder`、`persistence`

## Impact
- 不触碰 dataset、ground_truth、CI workflow、Vision 参数。
- 本机无法编译 Swift；构建与 UI 测试由后续 CI 验证。

## Out of Scope
- 相机、检测、OCR、字段提取、确认保存、详情、编辑、标签、导出。
