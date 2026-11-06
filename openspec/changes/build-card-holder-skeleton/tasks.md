# Tasks: Build Card Holder Skeleton

## Planning
- [x] 编写 proposal / design / tasks / specs Delta
- [x] 建立 openspec 配置与 npm 脚本（固定 openspec 1.13.2）

## Core Library (Sources/CardCore)
- [x] BusinessCard 模型与确定性展示字段
- [x] CardFieldValidation（email/phone/website，空值合法）
- [x] CardSearch（token-AND、大小写不敏感）
- [x] CardRepository 协议 + InMemoryCardRepository（actor）
- [x] MockCardFactory 预置名片
- [x] CardHolderViewModel / CardDetailViewModel

## Tests (Tests/CardCoreTests)
- [x] 编写 6 个测试文件（BusinessCard / FieldValidation / Search / Repository / Holder / Detail）
- [x] 覆盖 Codable 往返、T09 空字段、搜索、标签、并发保存、错误路径

## iOS Views
- [x] CardReplicaApp（启动壳 + UI 测试数据注入）
- [x] CardHolderView（列表 / 空态 / 搜索 / 扫描入口）
- [x] CardDetailView（详情 / 编辑 / 标签 / 删除）
- [x] ScanEntryView（扫描入口页，拍摄与导入留 W3）

## Xcode Project
- [x] 手写 project.pbxproj（objectVersion 56，App + UITests 双 Target）
- [x] 共享 scheme（CardReplica.xcscheme）

## UI Tests (UITests)
- [x] 编写 5 个场景（T01 空态 / T02 扫描入口 / T12 列表 / T13 详情字段 / T17 删除）

## Verification Gates（在实验室 Mac 回填）
- [ ] `swift test` 全绿（Windows 本机无法运行 Swift）
- [ ] `xcodebuild build-for-testing` 通过
- [ ] 模拟器运行 UI 测试通过
- [ ] `npx openspec@1.13.2 validate` 通过
- [ ] 回填验证报告并归档本变更

## 验收说明
- [ ] 每个勾选项均须附真实证据（日志/报告/截图）才能保持勾选状态；骨架代码与测试已写入，运行类验证待 Mac。
