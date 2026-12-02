# Proposal: Rebuild v2 Management

## Why
R6 之后名片能存进列表，但点不开、改不了、搜不到：列表行是裸展示，搜索页仍是占位页，详情页是未编译的旧文件。R7 补齐名片夹的管理界面——详情、编辑保存、真实搜索、标签增删与筛选、删除后立即消失（T13–T17）。

## What Changes
- `CardDetailViewModel` 增加 `canSaveDraft`，`saveDraft()` 对空卡（姓名与公司皆空）拒绝写入并提示。
- 新增 `iOS/Features/CardList/CardDetailView.swift`：只读字段、标签胶囊与增删、内联编辑、删除确认。
- 搜索占位页改名 `CardSearchView` 并重写：搜索框、清除、标签筛选、结果列表与空结果提示。
- `CardListView` 行改为可点击，`navigationDestination(item:)` 进入详情；搜索入口接到真实搜索页。
- 删除三个根目录下的废弃页面（旧详情页、旧扫描结果页、旧四角调整页），并清理 pbxproj。
- 新增 5 个 UI 用例与 2 个 VM 单测。

## Capabilities
- **Modified Capabilities**: `card-holder`
- **Added Capabilities**: `card-detail`

## Impact
- 详情页与列表共用同一个 `CardRepository` 实例（`scanFlow.repository`），不新建仓库。
- 不改扫描管线、抽取规则、数据集、CI 脚本与基线；不改 `CardRepository` 协议。

## Out of Scope
- 真实方向检测与「已自动旋转」标记（留 R8）。
- 联系人导出（不在本批管理界面范围内）。
