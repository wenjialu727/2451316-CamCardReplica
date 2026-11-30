# Design: Build Card Holder Skeleton

## Decisions

### D1: MVVM 分层（对齐课程 MVVM 材料）
- View（SwiftUI，`iOS/`）只做渲染与手势；ViewModel（`@MainActor` + `ObservableObject` + `@Published`）持有状态与业务动作；Model 与 Repository 位于 CardCore。
- 依据：课程 MVVM 讲义（42 页）与老师 Demo 的 ViewModel 风格。

### D2: Repository 协议 + actor 内存实现
- 数据访问统一走 `CardRepository` 协议；`InMemoryCardRepository`（actor）线程安全、保持插入顺序。
- Feature 9 持久化以同一协议替换实现，ViewModel 零改动。

### D3: 确定性搜索语义
- 大小写不敏感、去首尾空白、按标点分词、多词 AND；只搜 name/company/jobTitle/mobile/phone/email（T15）。

### D4: 缺字段即空、绝不编造
- 所有字段可空；校验规则空值恒合法（T09 红线）；`displayName/summaryLine/isEmpty` 全部确定性。

### D5: 统一核心源文件（对齐老师 D6）
- `Sources/CardCore` 同时被 App Target 与 `Package.swift` 编译，核心逻辑只有一份源码，杜绝双份漂移。

### D6: UI 测试确定性数据注入
- 启动参数 `-uiTestSeededCards` 注入 `MockCardFactory.previewCards()`（3 张虚构名片），UI 测试无需访问持久层。

### D7: NavigationStack 值导航
- 列表行以 `BusinessCard` 值导航到详情；`onAppear` 重新加载保证保存/删除后返回列表即时一致（T12/T17）。

## State Transitions

- `CardHolderViewModel`：`loading → loaded`（`loadCards`）；`cards` 随 `addCard`/`deleteCard` 即时刷新。
- `CardDetailViewModel`：`viewing ⇄ editing`（`beginEditing`/`cancelEditing`/`saveDraft`）；`card` 仅经持久化成功后更新。
- 搜索为纯函数过滤，不改变 `cards` 本身。
