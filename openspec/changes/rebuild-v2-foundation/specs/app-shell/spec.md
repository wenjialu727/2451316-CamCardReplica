# App Shell Specification (Delta)

## Purpose
MODIFIED 增量契约：依赖注入与组合根。

## MODIFIED Requirements
### Requirement: Native application shell
应用 SHALL 以原生 SwiftUI App 启动并进入名片夹首页，支持 iOS 17 及以上的 iPhone 和 iPad。组合根 SHALL 显式构造仓库、图片存储、时钟与标识符，并注入视图模型；禁止新增单例或全局可变状态。

#### Scenario: App launch
- **WHEN** 用户从系统启动应用
- **THEN** 进入名片夹首页，不要求登录、联网或授予权限

#### Scenario: Dependencies are injected
- **WHEN** 组合根创建视图模型
- **THEN** 仓库、图片存储、时钟与标识符通过构造器显式注入，无全局单例
