# Confirmation Specification (Delta)

## Purpose
ADDED 增量契约：Feature 6 的人工校验确认页（T11），使「结构化字段 → 人工修正 → 最终联系人」的写入动作必须经过用户确认；确认前不得向名片夹写入任何数据。

## ADDED Requirements
### Requirement: Review-then-save flow
扫描流程 SHALL 为「识别 → 确认 → 保存」：识别与提取完成后进入确认页，仅当用户点击保存时，组装后的名片才写入仓库；取消不得产生任何写入副作用。

#### Scenario: Cancel discards nothing
- **WHEN** 用户进入确认页后点击取消
- **THEN** 仓库中不出现新名片，识别/提取中间态被丢弃

### Requirement: Editable confirmed fields
确认页 SHALL 允许用户在保存前修改全部结构化字段（姓名/公司/职位/部门/手机/电话/传真/邮箱/网址/地址/备注），保存内容以用户修正后的值为准（T11）。

#### Scenario: Manual correction persists
- **WHEN** 用户把姓名字段从识别值改为正确值后保存
- **THEN** 仓库中保存的名片姓名为修正后的值

### Requirement: Provenance visibility
确认页 SHALL 展示识别中间态：可查看原始 OCR 行输出（T07），并逐字段显示来源行与置信度；needsReview 字段 SHALL 以视觉标记高亮。

#### Scenario: Review banner
- **WHEN** 存在 1 个及以上 needsReview 字段
- **THEN** 确认页顶部显示待复核数量提示，且对应字段行显示来源行与置信度

### Requirement: Empty-card guard
当名片既无姓名也无公司时，确认页 SHALL 禁止保存并提示用户（T09 精神：不得以空卡片污染名片夹）。

#### Scenario: Empty draft rejected
- **WHEN** 姓名与公司均为空时点击保存
- **THEN** 保存被拒绝，显示提示，名片夹无新增

### Requirement: Unmatched lines visibility
确认页 SHALL 展示未能归类的行文本，使提取层的透明兜底可见，不静默丢弃 OCR 内容。

#### Scenario: Unmatched line shown
- **WHEN** 提取结果包含 unmatchedLines
- **THEN** 确认页显示「未能归类的内容」区块并列出这些行
