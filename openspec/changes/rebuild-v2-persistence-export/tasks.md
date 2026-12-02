# Tasks

## 1. 手动建卡
- [x] 1.1 新增 `ManualCardView`（空白 `CardDetailViewModel`，进页 `beginEditing`）
- [x] 1.2 14 个 `editorField_<key>`、`editorSaveButton`/`editorCancelButton`、`editorError`
- [x] 1.3 `CardListView`「+」菜单：`addCardButton` 含 `scanEntry`/`manualEntryButton`
- [x] 1.4 保存成功关闭并 `loadCards()`；空卡禁用保存

## 2. T18 持久化
- [x] 2.1 确认 `-uiTestPersistentStore` + `UITEST_STORE_DIR` 接线（已存在）
- [x] 2.2 新增 `testPersistedCardSurvivesRelaunch`

## 3. T19 导出
- [x] 3.1 新增 `ExportSheet`（displayName 升序、VCF 文本预览、ShareLink、关闭）
- [x] 3.2 `CardListView` 新增 `exportButton` 与 sheet
- [x] 3.3 新增 `testExportProducesVCardText`
- [x] 3.4 新增 `ExportOrderingTests`

## 4. 工程与文档
- [x] 4.1 pbxproj 登记 `ManualCardView` 与 `ExportSheet`
- [x] 4.2 追踪表补三行；AGENTS 目录树更新
