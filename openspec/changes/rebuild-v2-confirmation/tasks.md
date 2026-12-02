# Tasks

## 1. ViewModel
- [x] 1.1 注入 `clock` / `identifier`（保留默认值，三参调用不受影响）
- [x] 1.2 `save` 显式 `id` / `createdAt`；`saveScan` 图片名用注入 ID
- [x] 1.3 新增 `source(for:)` / `reviewCount` / `hasReview`

## 2. 确认页
- [x] 2.1 `ScanCorrectedView` 改名 `CardConfirmView` 并重写
- [x] 2.2 14 字段编辑、溯源、待复核高亮、未归类区块
- [x] 2.3 取消不写、保存成功后回调、图片失败 alert

## 3. 接线
- [x] 3.1 `ScanFlowDependencies` 增加抽取器/仓库/图床/时钟/ID
- [x] 3.2 `ScanDraftView` 识别后抽取并 push 确认页
- [x] 3.3 `ScanEntryView` / `CardListView` 增加 `onSaved` 并刷新
- [x] 3.4 `AppDependencies` 解析 `-uiTestEmptyStore` 并注入扫描流程

## 4. 清理与工程
- [x] 4.1 删除 `iOS/ScanConfirmView.swift` 与 pbxproj 引用
- [x] 4.2 pbxproj 确认页路径改名

## 5. 测试
- [x] 5.1 3 个 VM 单测（注入 ID/时钟、source(for:)、reviewCount）
- [x] 5.2 2 个 UI 用例（预填、人工修正后保存可见）
