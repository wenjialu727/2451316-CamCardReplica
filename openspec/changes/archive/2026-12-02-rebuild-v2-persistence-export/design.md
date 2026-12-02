# Design

## 手动建卡
`ManualCardView` 复用 `CardDetailViewModel`：以空白 `BusinessCard()` 与 `scanFlow.repository` 构造，`onAppear` 调 `beginEditing()` 同步空白草稿。保存走 `saveDraft()`，成功后调用 `onSaved`（`CardListView` 关闭 sheet 并 `loadCards()`）。`canSaveDraft` 为姓名或公司 trim 后非空，空卡时 `editorSaveButton` 禁用。

## 入口
`CardListView` 的「+」改为 `Menu`，标识符 `addCardButton`；两个菜单项保留 `scanEntry` 标识符（行为不变）与新的 `manualEntryButton`。手动输入用 `sheet(item:)` 呈现，避免同一视图上多个 `.sheet(isPresented:)` 互相覆盖。

## 导出
`ExportSheet` 接收全部名片，按 `displayName` 升序排序后用 `VCardBuilder.vCard(_:)` 拼成单个 VCF 文档；`exportText` 用 `fixedSize(horizontal: false, vertical: true)` 保证不截断，`textSelection(.enabled)` 便于复制；分享用 `ShareLink(item:)`。不写通讯录。

## T18 隔离目录
`AppDependencies.resolvedStoreDirectory()` 在 `-uiTestPersistentStore` 且存在 `UITEST_STORE_DIR` 时使用该目录；UI 用例为每次运行生成唯一临时目录，两次启动复用同一目录，确保「杀进程重开数据仍在」且不污染其它用例。
