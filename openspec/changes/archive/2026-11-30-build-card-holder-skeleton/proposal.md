# Proposal: Build Card Holder Skeleton

## Why

Homework1 要求以 SDD 方式对 CamCard 做 100% 黑盒复刻：先以规格钉死行为，再以增量实现推进，禁止一次性提示生成整个 App。本变更是全工程第一个实现增量，交付 W1 规格 + W2 骨架：一个可运行的原生 SwiftUI App 壳，名片夹首页与详情页可浏览、可搜索、可增删，并建立确定性核心库与测试地基，使后续 7 个增量（扫描、识别、字段提取、校验、持久化、导出等）可在稳定契约上叠加。

## What Changes

新增原生 iOS 工程（CardReplica）与 SwiftPM 包（CardCore，与 App Target 编译同一份核心源文件）：

- App Shell：SwiftUI App 启动进入名片夹，支持 UI 测试数据注入。
- Data Model：BusinessCard 结构化记录 + 确定性展示字段 + 字段校验 + Codable 契约。
- Card Holder：列表 / 空态 / 扫描入口 / 搜索 / 增删即时的名片夹首页。

## Capabilities

- **New Capabilities**: `data-model`、`card-holder`
- **Modified Capabilities**: `app-shell`（首版原生壳）

## Impact

- 无外部服务、无网络、无权限依赖。
- App Target 与 Package 编译同一份 `Sources/CardCore`，避免核心逻辑双份漂移。
- 核心库与 ViewModel 位于非 UI 层，可直接由 `swift test` 覆盖，不受 SwiftUI 运行环境限制。
- 本机（Windows）无法编译 SwiftUI；构建与模拟器验证在实验室 Mac 回填（见验证报告缺口声明）。

## Out of Scope

- 扫描、拍摄、相册导入、区域检测、矫正（W3）
- OCR 与字段提取、确定性评估（W3/W4）
- 字段人工确认与校验流程（W4）
- 本地持久化（W5）
- 导出 CSV / vCard（W5）
- 重复检测、批量扫描、账户与云同步（W6）
