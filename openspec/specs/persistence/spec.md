# Persistence Specification

## Purpose
规定本地持久化（Feature 9 / T18）：以 JSON 文件仓库保存全部名片并在启动时加载，写入采用原子写避免半写损坏，扫描原图与矫正图落盘后回填引用，删除名片时同步清理图片避免孤儿文件。

## Requirements
### Requirement: JSON file repository (T18)
系统 SHALL 提供遵循 `CardRepository` 协议的 `JSONFileCardRepository`，将全部名片以 Codable JSON 持久化到本地文件，并在启动时加载；保存/删除后立即写回，保证杀进程重开后数据仍在。

#### Scenario: Save then relaunch
- **WHEN** 保存名片后杀进程并重启
- **THEN** 名片及其修正字段、标签、备注、图片文件名引用均保留

#### Scenario: Corrupt store recovers
- **WHEN** 存储文件损坏或不可解码
- **THEN** 回退为空库并保留错误信息，不崩溃

### Requirement: Atomic persistence
写入 SHALL 采用原子写（临时文件 + 替换），避免半写损坏。

#### Scenario: Interrupted write
- **WHEN** 写入过程中被中断
- **THEN** 存储文件保持上次完整状态或完整新状态，不出现半写文件

### Requirement: Card image persistence
系统 SHALL 将扫描产生的原图与矫正图编码为 PNG 落盘，并回填名片图片文件名引用；详情页 SHALL 从磁盘加载并显示原图。

#### Scenario: Image survives relaunch
- **WHEN** 保存含原图的名片后重启
- **THEN** 原图文件仍存在且详情页可加载显示

### Requirement: Image lifecycle
删除名片 SHALL 同步删除其引用的图片文件，避免孤儿文件。

#### Scenario: Delete removes images
- **WHEN** 删除一张含原图的名片
- **THEN** 该名片引用的图片文件一并删除
