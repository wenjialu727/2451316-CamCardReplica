# Card Holder Specification (Delta)

## Purpose
R7 增量：列表行可点击进入详情；搜索页由占位页升级为真实搜索页并支持标签筛选；详情页删除后列表立即刷新。

## MODIFIED Requirements

### Requirement: Card list
名片夹 SHALL 按插入顺序展示名片列表，每行显示姓名（或公司回退）、职位与公司的摘要行，以及邮箱（如有）；点击任意行 SHALL 进入该名片的详情页。

#### Scenario: Seeded list rendering
- **WHEN** 名片夹含已保存名片
- **THEN** 列表按插入顺序显示摘要行

#### Scenario: Row opens detail
- **WHEN** 用户点击列表中的一行
- **THEN** 进入该名片的详情页并显示其字段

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

### Requirement: Delete reflects immediately
删除名片后 SHALL 立即从列表消失（T17）；在详情页删除成功的名片 SHALL 使列表在返回时不再显示该名片。

#### Scenario: Delete then return
- **WHEN** 删除一张名片并返回名片夹
- **THEN** 该名片不再出现在列表

#### Scenario: Delete from detail
- **WHEN** 用户在详情页确认删除并返回名片夹
- **THEN** 该名片不再出现在列表，其他名片仍可见
