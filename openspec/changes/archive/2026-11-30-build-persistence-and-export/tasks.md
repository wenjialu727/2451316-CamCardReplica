# Tasks: Build Persistence & Export

## Planning
- [x] 编写 proposal / design / tasks / specs Delta（data-model / persistence / export）
- [x] 落 ADR-0001（持久化）与 ADR-0002（导出）+ 术语表
- [x] 确认实现顺序：数据模型 → 仓库 → 图片落盘 → 导出 → UI → 测试

## Data Model (CardCore)
- [x] `BusinessCard` Codable 数组往返契约单测（含 id/createdAt/tags/图片文件名引用）
- [x] 图片文件名引用语义落进 data-model Delta

## Persistence (CardCore)
- [x] `JSONFileCardRepository`（actor，遵循 `CardRepository`）
- [x] `CardImageStore`（CGImage → PNG 落盘 + URL 解析）
- [x] `JSONFileCardRepositoryTests`（往返/原子写/损坏回退/搜索/标签）
- [x] `CardImageStoreTests`（PNG 写盘/读回尺寸/删除）

## Export (CardCore)
- [x] `VCardBuilder`（VCF 3.0，字段映射 + 转义）
- [x] `VCardBuilderTests`（单卡/多卡/空字段/转义）

## UI (iOS/)
- [x] 详情页「导出」入口 + `fileExporter`
- [x] `CardDetailView` 从磁盘加载并显示原图
- [x] `AppDependencies` 注入文件仓库 + `-uiTestPersistentStore`
- [x] pbxproj 登记新文件

## Verification Gates（实验室 Mac / CI 回填）
- [x] `swift build` / `swift test` 全绿（run 42157854342）
- [x] `xcodebuild build` + 模拟器 UI 测试（含 T18 持久化，run 42157854342）
- [ ] `npx openspec validate --all --strict` 通过
- [x] 回填 docs/验证报告.md
- [ ] `openspec archive` 归档本变更（实验室/CI）

## 验收说明
- 每个勾选项须附真实证据（日志/报告/截图）；运行类验证待 CI/实验室，不提前勾选。
