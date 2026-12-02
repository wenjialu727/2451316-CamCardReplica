# Card Holder Specification (Delta)

## Purpose
R10 增量：把 `card-holder` 主干中 R1/R7 时代的占位描述对齐到当前 v2 实现——扫描入口改为真实相机/相册入口，移除已被真实 `Search` 取代的搜索占位 requirement。

## MODIFIED Requirements

### Requirement: Scan entry
名片夹 SHALL 提供扫描入口，点击进入扫描入口页（提供相机拍摄与相册导入两个入口），且可从扫描入口页返回名片夹（T02）。

#### Scenario: Enter scanner
- **WHEN** 点击扫描入口
- **THEN** 进入扫描入口页，可选择相机或相册，并可返回名片夹

#### Scenario: Cancel returns without residual state
- **WHEN** 从扫描入口页或其后任一环节取消并返回名片夹
- **THEN** 不残留草稿与识别中间态，名片夹状态与进入前一致（T20a）

## REMOVED Requirements

### Requirement: Search entry placeholder
移除原因：v2 的 `Search` requirement 已是真实搜索页（搜索框、标签筛选胶囊、结果列表），占位 requirement 冗余且描述过期（「查询逻辑在 R7 实现」已不成立）。`Search` requirement 本身保持不动。
