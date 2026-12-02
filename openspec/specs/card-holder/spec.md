# Card Holder Specification

## Purpose
规定名片夹首页行为（Feature 1）：列表、空态、扫描入口、搜索入口、添加后立即可见、删除后立即消失，并定义确定性搜索语义（T01/T12/T15/T17）。

## Requirements

### Requirement: Card list
名片夹 SHALL 按插入顺序展示名片列表，每行显示姓名（或公司回退）、职位与公司的摘要行，以及邮箱（如有）；点击任意行 SHALL 进入该名片的详情页。

#### Scenario: Seeded list rendering
- **WHEN** 名片夹含已保存名片
- **THEN** 列表按插入顺序显示摘要行

#### Scenario: Row opens detail
- **WHEN** 用户点击列表中的一行
- **THEN** 进入该名片的详情页并显示其字段

### Requirement: Empty state
首次启动或无名片时，名片夹 SHALL 显示空态（引导扫描），而非空白页（T01）。空态 SHALL 同时展示扫描按钮。

#### Scenario: First launch
- **WHEN** 全新应用首次进入名片夹
- **THEN** 显示空态提示与扫描入口，不显示任何名片条目

### Requirement: Scan entry
名片夹 SHALL 提供扫描入口，点击进入扫描占位页（T02），且可从扫描占位页返回。R1 阶段扫描页仅展示「扫描功能在 R2 接入」占位文案，不实现采集、检测或 OCR。

#### Scenario: Enter scanner
- **WHEN** 点击扫描入口
- **THEN** 进入扫描占位页并可返回名片夹

### Requirement: Search
名片夹 SHALL 支持按 name、company、jobTitle、department、mobile、phone、fax、email 搜索（T15）：大小写不敏感、去首尾空白、多词 AND 语义。搜索页 SHALL 展示搜索框、标签筛选胶囊与结果列表，并支持清除搜索文本与标签筛选。

#### Scenario: Search by company
- **WHEN** 输入公司关键词
- **THEN** 列表过滤为匹配的名片

#### Scenario: Empty query
- **WHEN** 搜索框为空
- **THEN** 显示全部名片

#### Scenario: Tag chip filters results
- **WHEN** 用户点击某个标签胶囊
- **THEN** 结果只包含带有该标签的名片；再次点击该胶囊清除筛选

### Requirement: Add reflects immediately
保存名片后 SHALL 立即可见地出现在名片夹列表（T12）。

#### Scenario: Save then return
- **WHEN** 保存一张新名片并返回名片夹
- **THEN** 新名片立即出现在列表

### Requirement: Delete reflects immediately
删除名片后 SHALL 立即从列表消失（T17）；在详情页删除成功的名片 SHALL 使列表在返回时不再显示该名片。

#### Scenario: Delete then return
- **WHEN** 删除一张名片并返回名片夹
- **THEN** 该名片不再出现在列表

#### Scenario: Delete from detail
- **WHEN** 用户在详情页确认删除并返回名片夹
- **THEN** 该名片不再出现在列表，其他名片仍可见

### Requirement: Manual card creation entry
名片夹 SHALL 在导航栏「+」菜单（`addCardButton`）中提供「扫描名片」（`scanEntry`）与「手动输入」（`manualEntryButton`）两条路径。手动输入 SHALL 打开空白可编辑表单（字段标识符 `editorField_<key>`，无图片引用）；姓名与公司 trim 后均为空时保存按钮 SHALL 禁用。保存 SHALL 走同一 `CardRepository` 路径，返回列表后立即可见。

#### Scenario: Create card manually
- **WHEN** 用户在名片夹点击「+ → 手动输入」，填写姓名与公司后保存
- **THEN** 名片写入仓库并立即出现在名片夹列表

#### Scenario: Empty manual draft rejected
- **WHEN** 手动输入表单中姓名与公司均为空
- **THEN** 保存按钮处于禁用状态，名片夹无新增

#### Scenario: Manual card has no image reference
- **WHEN** 手动新建的名片保存成功
- **THEN** 该名片的 originalImageFileName 与 processedImageFileName 均为 nil

#### Scenario: Scan entry still reachable
- **WHEN** 名片夹显示「+」菜单
- **THEN** 「扫描名片」路径仍可进入扫描页，原有扫描工作流不受影响

### Requirement: Search entry placeholder
名片夹 SHALL 提供搜索入口，点击进入搜索占位页；查询逻辑在 R7 实现。

#### Scenario: Enter search placeholder
- **WHEN** 点击搜索入口
- **THEN** 进入搜索占位页
