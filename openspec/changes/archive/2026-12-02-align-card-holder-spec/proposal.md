# Proposal: Align Card-Holder Spec With the v2 Implementation

## Why
R9 归档后，`openspec/specs/card-holder/spec.md` 仍保留 R1/R7 时代的占位描述：`Scan entry` 要求进入「扫描占位页」并展示「扫描功能在 R2 接入」占位文案，`Search entry placeholder` 要求「查询逻辑在 R7 实现」。这与当前已实现的真实扫描入口（相机 + 相册）和真实搜索页（v2 的 `Search` requirement）直接矛盾，导致主干规格与实现口径不一致。

## What Changes
- **MODIFIED `Scan entry`**：改为「点击进入扫描入口页，提供相机拍摄与相册导入两个入口，可返回名片夹」；保留 `Enter scanner` 场景（T02），新增 `Cancel returns without residual state` 场景（T20a）。
- **REMOVED `Search entry placeholder`**：v2 的 `Search` requirement 已是真实搜索页，占位 requirement 冗余。移除原因：R7 已用真实 `Search` requirement 取代占位页，`Search` requirement 本身保持不动。
- 归档后 `openspec/specs/card-holder/spec.md` 中不再出现「占位」「R1 阶段」「R7 实现」等历史措辞。

## Capabilities
- **Modified Capabilities**: `card-holder`

## Impact
- 仅规格文案对齐，不改任何 Swift 代码、pbxproj、数据集或评估器。
- `Search` requirement 的 3 个场景与 `Manual card creation entry` 等其余 requirement 不动。

## Out of Scope
- 搜索能力本身的行为变更。
- 全量文档英译（单独批次）。
