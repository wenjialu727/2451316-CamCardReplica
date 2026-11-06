# Proposal: Build Persistence & Export (Features 9-10)

## Why

Homework1 六周计划中 W5 的任务是交付两个确定性功能：本地持久化（Feature 9，T18）与联系人导出（Feature 10，T19）。当前 `AppDependencies.repository` 注入的是 `InMemoryCardRepository`，杀进程即丢；扫描流程产生的原图/矫正图从未落盘（`originalImageFileName` / `processedImageFileName` 恒为 nil）；应用也没有任何导出能力。本变更在 W1–W4 已冻结的模型与仓库契约之上补齐这两块，使工作流做到「保存 → 杀进程 → 重开 → 仍在 → 可导出」。

## What Changes

- **data-model**（修改）：明确 `BusinessCard` 的持久化编码契约（Codable 数组往返）与图片文件名引用语义（指向已落盘 PNG，可为 nil）。
- **persistence**（新能力）：`JSONFileCardRepository`（actor，Codable JSON 文件、原子写、损坏回退空库）遵循现有 `CardRepository` 协议；`CardImageStore` 把 CGImage 编码为 PNG 落盘。
- **export**（新能力）：`VCardBuilder` 生成 VCF 3.0 文本（字段映射 + vCard 转义）；iOS 层经 `fileExporter` 导出到「文件」App。

## Capabilities

- **New Capabilities**: `persistence`、`export`
- **Modified Capabilities**: `data-model`

## Impact

- T18 可被 CI 单测（临时目录 JSON 往返）与模拟器 UI 测试（保存 → terminate → relaunch）覆盖。
- T19 的字段映射与转义由 `VCardBuilder` 单测覆盖；导出 UI 受 `fileExporter` 系统界面限制，以人工清单 M17 兜底。
- 相机/真机拍摄仍属真机待测项，不在本变更范围。
- 图片落盘补齐后，详情页从「显示文件名占位」升级为「实际加载显示原图」。

## Out of Scope

- 写入系统通讯录（Contacts framework + 权限弹窗）
- 云账号同步、多设备同步、CRM 同步
- 拍摄界面（AVCaptureSession 取景/快门，真机 pass）
- Core Data / SwiftData 迁移与索引
