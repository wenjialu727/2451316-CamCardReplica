# Proposal: Rebuild v2 Persistence and Export

## Why
R7 补齐了详情、编辑、搜索、标签与删除，但「+」入口只有扫描、没有手动建卡 UI；T18 的重启持久化尚无 UI 用例；T19 的 VCF 导出在 R7 详情页重写后没有入口。R8 收口这三点，并清理 AGENTS 目录树里的旧文件名。

## What Changes
- 新增 `ManualCardView`：空白可编辑表单（复用 `CardDetailViewModel` 与同一个 `CardRepository`），保存后关闭并刷新列表；空卡时保存禁用。
- `CardListView` 导航栏「+」改为 `addCardButton` 菜单，含 `scanEntry`（行为不变）与 `manualEntryButton`；新增 `exportButton`。
- 新增 `ExportSheet`：全部名片按 displayName 升序拼成 VCF 文本，显示张数、可选文本、`ShareLink` 与关闭；不写系统通讯录。
- 新增 UI 用例 T18（手动建卡 → 杀进程重开仍在）、T19（导出文本含 VCARD/FN/TEL）；新增导出排序单测。
- 文档：追踪表补 T18/T19/手动建卡三行；AGENTS 目录树更新为实际文件。

## Capabilities
- **Modified Capabilities**: `persistence`, `export`, `card-holder`

## Impact
- 不改 `VCardBuilder`、`CardFieldExtractor`、`JSONCardRepository` 语义；不改存储格式。
- `-uiTestPersistentStore` + `UITEST_STORE_DIR` 接线已存在，本批只补 UI 用例。

## Out of Scope
- 真实方向检测（留 R8.1）。
- Contacts 写入（T19 仅要求文本/分享）。
