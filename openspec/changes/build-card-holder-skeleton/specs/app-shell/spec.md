# App Shell Specification (Delta)

## Purpose
ADDED 增量契约：首版原生 App 壳。

## ADDED Requirements
### Requirement: Native application shell
应用 SHALL 以原生 SwiftUI App 启动并进入名片夹首页，支持 iOS 17 及以上。

#### Scenario: App launch
- **WHEN** 用户从系统启动应用
- **THEN** 进入名片夹首页，不要求登录、联网或授予权限

### Requirement: Test data seeding
应用 SHALL 支持通过启动参数 `-uiTestSeededCards` 注入固定 Mock 数据，供 UI 测试获得确定性初始状态。

#### Scenario: Seeded launch
- **WHEN** 以 `-uiTestSeededCards` 参数启动
- **THEN** 名片夹包含 3 张预置名片，且仅存在于测试启动中
