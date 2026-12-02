# Design

## 详情页
`CardDetailView` 持有 `@StateObject CardDetailViewModel`。只读态用 `ScrollView + VStack` 而非 `Form`：`Form` 的屏外行是懒加载的，UI 测试无法在层级里找到地址、备注等靠后字段。字段顺序取 `FieldKey.allCases`，备注单列一块，空值显示「—」。标签以胶囊展示，移除按钮按标签命名 `removeTagButton_<tag>`。

## 编辑与保存
编辑态同屏渲染 14 个 `editField_<key>` 输入框；底部固定操作栏（`safeAreaInset`）放取消与保存。`canSaveDraft` 与确认页 `canSave` 同口径：姓名或公司 trim 后非空。保存成功回调 `onChanged`，列表重新 `loadCards()`；取消只清空编辑态，不写仓库。

## 搜索与筛选
`CardSearchView` 复用 `CardHolderViewModel`（`@ObservedObject`），因此搜索文本、标签筛选与已加载名片和列表共享。结果列表用 `searchResult_<displayName>`，标签胶囊用 `tagChip_<tag>`，清除搜索用 `clearSearchButton`，空结果用 `searchEmpty`。

## 导航
`CardListView` 用 `navigationDestination(item: $selectedCard)` 进入详情；删除成功把 `selectedCard` 置空并刷新列表，实现「删除后立即消失」。搜索入口改用 `NavigationLink { CardSearchView(model: model) }`，标识符仍为 `searchEntry`。

## 仓库一致性
详情页与列表传入同一个 `scanFlow.repository` 实例，不新建仓库、不改 `CardRepository` 协议；标签与编辑复用既有 ViewModel 语义。
