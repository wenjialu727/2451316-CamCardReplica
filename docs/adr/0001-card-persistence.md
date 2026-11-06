# ADR-0001：名片本地持久化采用 Codable JSON 文件 + actor 仓库

- 状态：Proposed（待评审）
- 日期：2026-11-06
- 关联：Feature 9（本地持久化）、T18、`CardRepository`

## Context

T18 要求「扫描 → 识别 → 修正 → 保存 → 杀进程 → 重开」后，名片、原图引用、修正字段、标签、备注均保留。当前 `AppDependencies.repository` 注入的是 `InMemoryCardRepository`（actor，仅内存），进程退出即丢失。`BusinessCard` 与 `OcrResult` 均已实现 Codable + Sendable，具备直接序列化的契约基础。

## Decision

新增 `JSONFileCardRepository`，遵循现有 `CardRepository` 协议（actor），将全部名片以 `[BusinessCard]` 的 Codable 数组持久化到 Application Support 目录下的 `cards.json`；名片原图/矫正图以文件形式落到同目录的 `images/`，由 `BusinessCard.originalImageFileName / processedImageFileName` 保存文件名引用。

- 原子写：先写临时文件，再原子替换，避免半写损坏。
- 加载失败：损坏的 JSON 回退为空库并记录错误，不崩溃。
- 注入点：仅在 `AppDependencies.repository` 切换实现，View / ViewModel 不改动。

## Alternatives

- Core Data：能力更强，但引入托管对象上下文与 schema 迁移复杂度，macOS CI 单测成本高；`BusinessCard` 已是 Codable，无必要。
- SwiftData（iOS 17+）：贴合课程材料，但同样引入模型注解与迁移复杂度，且与「统一核心源码」边界更复杂；JSON 文件足以满足 T18。

## Consequences

- 正面：T18 可用临时目录单测覆盖；实现小、可审计；与现有 Codable 契约一致。
- 代价：无查询/索引能力（数据量小，可接受）；需自行处理写入原子性与损坏恢复。
- 遗留：原图文件生命周期（删除名片时是否同步删除图片文件）需在实现时明确。
