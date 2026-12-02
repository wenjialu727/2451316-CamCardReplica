# Persistence Specification (Delta)

## Purpose
R8 增量：明确 T18 的「杀进程重开数据仍在」，并为 UI 测试提供隔离存储目录口径。

## MODIFIED Requirements

### Requirement: JSON file repository (T18)
系统 SHALL 提供遵循 `CardRepository` 协议的 JSON 文件仓库，将全部名片以 Codable JSON 持久化到本地文件，并在启动时加载；保存/删除后立即写回，保证杀进程重开后数据仍在。写盘 SHALL 具备事务语义：只有持久化成功后才提交内存状态，持久化失败时内存保持调用前状态并把错误原样上抛。UI 测试 SHALL 可通过 `-uiTestPersistentStore` 启动参数与 `UITEST_STORE_DIR` 环境变量指定隔离的存储目录。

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
- **THEN** 回退为空库并保留错误信息，不崩溃
