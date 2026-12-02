# App Shell Specification

## Purpose
规定复刻应用的原生启动壳行为：SwiftUI App 以名片夹首页为根，支持 iOS 17 及以上，不依赖登录、联网或权限即可运行，并为 UI 测试提供确定性的数据注入方式。

## Requirements

### Requirement: Native application shell
应用 SHALL 以原生 SwiftUI App 启动并进入名片夹首页，支持 iOS 17 及以上的 iPhone 和 iPad。组合根 SHALL 显式构造仓库、图片存储、时钟与标识符，并注入视图模型；禁止新增单例或全局可变状态。

#### Scenario: App launch
- **WHEN** 用户从系统启动应用
- **THEN** 进入名片夹首页，不要求登录、联网或授予权限

#### Scenario: Dependencies are injected
- **WHEN** 组合根创建视图模型
- **THEN** 仓库、图片存储、时钟与标识符通过构造器显式注入，无全局单例

### Requirement: Test data seeding
应用 SHALL 支持通过启动参数 `-uiTestSeededCards` 注入固定 Mock 数据，供 UI 测试获得确定性初始状态。

#### Scenario: Seeded launch
- **WHEN** 以 `-uiTestSeededCards` 参数启动
- **THEN** 名片夹包含 3 张预置名片，且这些名片仅存在于测试启动中

#### Scenario: Normal launch stays empty
- **WHEN** 不以测试参数启动
- **THEN** 名片夹为空，不包含 Mock 数据
