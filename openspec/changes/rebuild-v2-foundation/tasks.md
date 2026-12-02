# Tasks

## 1. 核心层重构
- [x] 1.1 将 BusinessCard 移至 Sources/CardCore/Model/，新增 CardField 枚举
- [x] 1.2 将 CardRepository 协议与 InMemoryCardRepository 移至 Sources/CardCore/Repository/
- [x] 1.3 以 JSONCardRepository 替代 JSONFileCardRepository，保留原子写并新增损坏文件备份
- [x] 1.4 将 CardImageStore 移至 Sources/CardCore/Repository/
- [x] 1.5 新增 Sources/CardCore/Platform/Clock 与 Identifier 协议及默认实现
- [x] 1.6 删除旧文件，不留两份实现

## 2. 依赖注入
- [x] 2.1 AppDependencies 改为显式构造仓库、图片存储、时钟、标识符
- [x] 2.2 禁止新增单例或全局可变状态

## 3. UI 骨架
- [x] 3.1 新增 iOS/Features/CardList/CardListView（空态、列表、扫描入口、搜索入口）
- [x] 3.2 新增 iOS/Features/Scanner/ScannerPlaceholderView（显示「扫描功能在 R2 接入」）
- [x] 3.3 新增 iOS/Features/Search/SearchPlaceholderView
- [x] 3.4 更新 CardReplicaApp 以 CardListView 为根视图
- [x] 3.5 删除旧 iOS/CardHolderView.swift

## 4. 测试
- [x] 4.1 新增 RepositoryTests：保存、读取、删除、原子写、损坏回退备份、旧格式 fixture
- [x] 4.2 新增 CardListQueryTests：空列表、有卡片、增删后列表长度
- [x] 4.3 重写 UITests：T01 首启空态、T02 进入占位扫描页并返回
- [x] 4.4 更新 project.pbxproj 注册新文件并移除旧文件

## 5. 规格
- [x] 5.1 创建 rebuild-v2-foundation 变更（proposal / tasks / design / delta）
- [x] 5.2 delta 覆盖依赖注入、仓库协议与旧数据兼容、空态与扫描入口（T01/T02）

## 6. 自查
- [x] 6.1 本机不跑 swift build/test（无工具链）
- [x] 6.2 npx --no-install openspec validate --all --strict：11 passed（10 主干 spec + 1 新变更），0 failed
- [x] 6.3 git status 干净
