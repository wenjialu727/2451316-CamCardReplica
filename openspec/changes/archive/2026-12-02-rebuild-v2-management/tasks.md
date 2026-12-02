# Tasks

## 1. ViewModel
- [x] 1.1 `CardDetailViewModel` 新增 `canSaveDraft`
- [x] 1.2 `saveDraft()` 对空卡拒绝写入并提示

## 2. 详情页
- [x] 2.1 新增 `CardDetailView`（只读字段 + 备注 + 标签胶囊）
- [x] 2.2 内联编辑 14 个字段、保存/取消
- [x] 2.3 标签新增与移除
- [x] 2.4 删除确认，成功后回调列表刷新

## 3. 搜索页
- [x] 3.1 搜索占位页改名 `CardSearchView` 并重写
- [x] 3.2 搜索框、清除、标签筛选、结果列表、空结果提示

## 4. 接线
- [x] 4.1 `CardListView` 行点击进详情（`navigationDestination(item:)`）
- [x] 4.2 搜索入口接到 `CardSearchView`

## 5. 清理与工程
- [x] 5.1 删除根目录下三个废弃页面（旧详情页/旧扫描结果页/旧四角调整页）
- [x] 5.2 pbxproj 删除 3 组引用，登记 2 个新文件

## 6. 测试
- [x] 6.1 2 个 VM 单测（空卡拒绝、仅公司可保存）
- [x] 6.2 5 个 UI 用例（T13–T17）
