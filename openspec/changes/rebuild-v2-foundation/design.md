# Design

## 模块边界
- Model：纯值类型与字段枚举，零 UI 依赖。
- Repository：协议 + 内存实现 + JSON 文件实现 + 图片存储。
- Platform：Clock / Identifier 抽象，便于测试注入。

## 数据兼容
BusinessCard 的 CodingKeys 与字段名不变；mobile2 / phone2 使用 decodeIfPresent 回退为空字符串，保证旧 JSON 可解码。

## 损坏文件处理
JSONCardRepository 初始化时若解码失败，将原文件重命名为 `<name>.corrupted` 后回退为空库，避免启动崩溃，同时保留现场供排查。

## 依赖注入
AppDependencies 为值类型，通过 makeDefault() 构造默认依赖图；视图模型通过构造器接收仓库，不引用全局状态。

## UI 范围
R1 仅交付可导航骨架：空态、列表、扫描占位、搜索占位。真实采集与查询在后续批次接入。

## 旧页面处理
R1 从 App Target 编译中排除旧 iOS 页面（ScanEntryView、ScanConfirmView、CardDetailView、CameraCaptureView、QuadAdjustView、ScanResultView），源文件保留。这些页面仍引用已移除的 AppDependencies 静态成员，且功能不属于 R1 范围；R2–R7 重写后重新接入编译。
