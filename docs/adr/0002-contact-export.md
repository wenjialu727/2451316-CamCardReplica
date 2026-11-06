# ADR-0002：联系人导出采用 VCF 3.0 文件（导出到「文件」App）

- 状态：Proposed（待评审）
- 日期：2026-11-06
- 关联：Feature 10（联系人导出）、T19、M17

## Context

T19 要求至少实现其一：存入系统通讯录，或导出 VCF/vCard；字段映射覆盖姓名、公司、职位、电话、邮箱、地址。

## Decision

选择导出 VCF（vCard 3.0）到「文件」App（`fileExporter`），用自研 `VCardBuilder` 从 `BusinessCard` 生成确定性 VCF 文本（含 N/FN/ORG/TITLE/TEL/EMAIL/ADR 及逗号/分号/换行的正确转义），一张或多张名片导出为单个文件。

## Alternatives

- Contacts framework（写入系统通讯录）：需要通讯录权限弹窗，UI 测试难驱动，且会污染用户真实通讯录。
- CNContactVCardSerialization：转义正确、代码少，但依赖 Contacts 框架，核心导出逻辑难以在 CardCore 内无框架依赖地单测；自研 builder 更利于纯 Swift 单测。可作为后续对照。

## Consequences

- 正面：无权限弹窗；导出内容可确定性单测（字段映射 + 转义）；符合 AGENTS.md 既定方向。
- 代价：需自行实现并测试 vCard 转义规则。
- 遗留：导出入口 UI（详情页或列表工具栏）与 fileExporter 的 UI 测试覆盖有限，M17 以人工清单验证。
