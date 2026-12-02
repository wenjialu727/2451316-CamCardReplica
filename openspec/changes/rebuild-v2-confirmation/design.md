# Design

## 依赖注入
`ScanConfirmViewModel` 的 `clock` / `identifier` 带默认值，既有三参调用与单测不受影响；`save` 用注入的 ID 与时间组装 `BusinessCard`，`saveScan` 用注入 ID 生成图片文件名。这保证测试与 UI 都可确定化，也不再直接调用 `UUID()`。

## 确认页
`CardConfirmView` 持有 `@StateObject ScanConfirmViewModel`，视图只读取 ViewModel 的 draft 绑定与三个只读辅助。字段顺序取自 `FieldKey.allCases`，与 BusinessCard 声明序一致；`source(for:)` 提供溯源行与置信度，`needsReview` 决定橙色高亮与「待复核」。

## 保存与返回
确认页保存成功后通过 `onSaved` 回调逐层收起：确认页 → 草稿 → 入口 → 列表的 `isPresented` 依次置 false，由列表回调 `loadCards()` 刷新。取消仅 `onCancel()`，不触碰仓库。图片写盘失败弹 alert，点「好」后再 `onSaved()`；卡片写入失败保持内联 `confirmError`，不 pop。

## 契约保持
`canSave`（姓名或公司非空）、`saveScan` 的「卡失败删图、图失败置空提示」语义、`syncDraft` 全部不变。`PhoneRule` 等其他抽取规则不改。

## 方向标记
R3 起管线没有方向判据，确认页本批不显示「已自动旋转」；真实方向检测留 R7/R8。
