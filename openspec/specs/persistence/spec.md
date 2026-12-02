# Persistence Specification

## Purpose
规定本地持久化（Feature 9 / T18）：以 JSON 文件仓库保存全部名片并在启动时加载，写入采用原子写避免半写损坏，扫描原图与矫正图落盘后回填引用，删除名片时同步清理图片避免孤儿文件。

## Requirements

### Requirement: JSON file repository (T18)
系统 SHALL 提供遵循 `CardRepository` 协议的 `JSONCardRepository`，将全部名片以 Codable JSON 持久化到本地文件，并在启动时加载；保存/删除后立即写回，保证杀进程重开后数据仍在。写盘 SHALL 具备事务语义：只有持久化成功后才提交内存状态，持久化失败时内存保持调用前状态并把错误原样上抛。存储文件损坏时 SHALL 将损坏文件备份为 `.corrupted` 并回退为空库，不崩溃。旧格式 JSON（缺少 `mobile2` / `phone2`）SHALL 仍能解码且字段不丢。UI 测试 SHALL 可通过 `-uiTestPersistentStore` 启动参数与 `UITEST_STORE_DIR` 环境变量指定隔离的存储目录。

#### Scenario: Save then relaunch
- **WHEN** 保存名片后杀进程并重启
- **THEN** 名片及其修正字段、标签、备注、图片文件名引用均保留

#### Scenario: Isolated test store directory
- **WHEN** 以 `-uiTestPersistentStore` 启动且设置 `UITEST_STORE_DIR`
- **THEN** 仓库读写该目录下的 `cards.json`，不触碰默认应用支持目录

#### Scenario: Persist failure keeps memory unchanged
- **WHEN** 保存名片时写盘失败（磁盘错误、目录不可写等）
- **THEN** 调用抛出错误，会话内不显示为已保存，内存中不出现该名片，重启后数据与调用前一致

#### Scenario: Update failure keeps previous value
- **WHEN** 修改已存在名片时写盘失败
- **THEN** 内存中仍为修改前的旧值，错误上抛给调用方

#### Scenario: Corrupt store recovers
- **WHEN** 存储文件损坏或不可解码
- **THEN** 损坏文件被备份为 `.corrupted`，仓库回退为空库并保留错误信息，不崩溃

#### Scenario: Legacy store decodes
- **WHEN** 加载缺少 `mobile2` / `phone2` 字段的旧格式 JSON
- **THEN** 名片正常解码，缺失字段回退为空字符串，其余字段保留

### Requirement: Atomic persistence
写入 SHALL 采用原子写（临时文件 + 替换），避免半写损坏。

#### Scenario: Interrupted write
- **WHEN** 写入过程中被中断
- **THEN** 存储文件保持上次完整状态或完整新状态，不出现半写文件

### Requirement: Card image persistence
系统 SHALL 将扫描产生的原图与矫正图编码为 PNG 落盘，并回填名片图片文件名引用；详情页 SHALL 从磁盘加载并显示原图。图片写盘失败 SHALL NOT 让名片引用不存在的文件：失败时该引用置空，名片本身仍按事务语义保存。

#### Scenario: Image survives relaunch
- **WHEN** 保存含原图的名片后重启
- **THEN** 原图文件仍存在且详情页可加载显示

#### Scenario: Image write failure leaves no dangling reference
- **WHEN** 原图或矫正图写盘失败但名片 JSON 写入成功
- **THEN** 名片保存成功且对应图片文件名为 nil，重启后详情页不引用任何缺失文件

### Requirement: Image lifecycle
删除名片 SHALL 同步删除其引用的图片文件，避免孤儿文件。

#### Scenario: Delete removes images
- **WHEN** 删除一张含原图的名片
- **THEN** 该名片引用的图片文件一并删除
