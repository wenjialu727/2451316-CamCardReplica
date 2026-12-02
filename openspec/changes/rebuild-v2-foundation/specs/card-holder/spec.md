# Card Holder Specification (Delta)

## Purpose
MODIFIED 增量契约：空态与扫描入口（R1 骨架）。

## MODIFIED Requirements
### Requirement: Scan entry
名片夹 SHALL 提供扫描入口，点击进入扫描占位页（T02），且可从扫描占位页返回。R1 阶段扫描页仅展示「扫描功能在 R2 接入」占位文案，不实现采集、检测或 OCR。

#### Scenario: Enter scanner
- **WHEN** 点击扫描入口
- **THEN** 进入扫描占位页并可返回名片夹

### Requirement: Empty state
首次启动或无名片时，名片夹 SHALL 显示空态（引导扫描），而非空白页（T01）。空态 SHALL 同时展示扫描按钮。

#### Scenario: First launch
- **WHEN** 全新应用首次进入名片夹
- **THEN** 显示空态提示与扫描入口，不显示任何名片条目

## ADDED Requirements
### Requirement: Search entry placeholder
名片夹 SHALL 提供搜索入口，点击进入搜索占位页；查询逻辑在 R7 实现。

#### Scenario: Enter search placeholder
- **WHEN** 点击搜索入口
- **THEN** 进入搜索占位页
