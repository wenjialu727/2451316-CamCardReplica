# Confirmation Specification

## Purpose
规定人工校验确认页（Feature 6 / T11）：先审后存的写入流程、可编辑字段、来源可见性与空卡拦截。

## Requirements

### Requirement: Review-then-save flow
扫描流程 SHALL 为「识别 → 确认 → 保存」：识别与提取完成后进入确认页，仅当用户点击保存时，组装后的名片才写入仓库；取消不得产生任何写入副作用。保存成功后 SHALL 由确认页 → 草稿 → 入口 → 列表逐层 state 回调收起并刷新名片夹，使新卡立即可见（T12）。

#### Scenario: Cancel discards nothing
- **WHEN** 用户进入确认页后点击取消
- **THEN** 仓库中不出现新名片，识别/提取中间态被丢弃

#### Scenario: Saved card returns to holder
- **WHEN** 用户点击保存且卡片写入成功
- **THEN** 逐层返回名片夹并刷新列表，新名片立即可见

### Requirement: Editable confirmed fields
确认页 SHALL 允许用户在保存前修改全部结构化字段（姓名/公司/职位/部门/手机/手机2/电话/电话2/传真/邮箱/邮箱2/网址/地址/备注），保存内容以用户修正后的值为准（T11）。

#### Scenario: Manual correction persists
- **WHEN** 用户把姓名字段从识别值改为正确值后保存
- **THEN** 仓库中保存的名片姓名为修正后的值

#### Scenario: Second phone editable
- **WHEN** 名片有两个手机号并显示手机与手机2 两个输入项
- **THEN** 用户可分别编辑两个号码，保存后 mobile 与 mobile2 各自持久化

### Requirement: Provenance visibility
确认页 SHALL 展示识别中间态：可查看原始 OCR 行输出（T07），并逐字段显示来源行与置信度；needsReview 字段 SHALL 以视觉标记高亮；当管线自动旋转过图像时 SHALL 显示「已自动旋转」标记。

#### Scenario: Review banner
- **WHEN** 存在 1 个及以上 needsReview 字段
- **THEN** 确认页顶部显示待复核数量提示，且对应字段行显示来源行与置信度

#### Scenario: Auto rotation marker
- **WHEN** 管线对当前图像采用了非 0° 方向
- **THEN** 确认页识别结果区显示「已自动旋转」标记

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

### Requirement: Region adjustment entry
确认页 SHALL 提供「调整识别区域」入口，使检测成功（已有 `cardRect`）与检测失败（`nil`）两种情况下用户都能调整四角：以当前检测框或近全图默认框作为 `initialQuad` 打开四角调整页，确认后以新四角重跑「透视矫正 → 方向纠正 → OCR → 字段提取」并刷新确认页。

#### Scenario: Adjust detected region
- **WHEN** 自动检测到名片区域后，用户点击「调整识别区域」并拖动四角后确认
- **THEN** 以新四角重新矫正与识别，确认页字段与原图/矫正图刷新，且不写入仓库

#### Scenario: Adjust when detection missed
- **WHEN** 未检测到名片区域时用户进入四角调整页
- **THEN** 以近全图默认框打开，确认后按用户四角重新识别并进入确认页

#### Scenario: Cancel adjustment keeps previous result
- **WHEN** 用户在四角调整页取消
- **THEN** 确认页保持调整前的识别结果不变

### Requirement: Image save failure feedback
保存过程中图片写盘失败时，确认页 SHALL 仍保存名片但把失败的图片引用置空，并向用户显示可见提示；名片 JSON 写盘失败时 SHALL 报错且不保存。卡片写入失败时 SHALL 删除本次已写入的图片，不留下孤儿文件。

#### Scenario: Image failure still saves card
- **WHEN** 原图或矫正图写盘失败但名片保存成功
- **THEN** 名片进入名片夹且图片引用为空，界面提示图片保存失败

#### Scenario: Card save failure reports error
- **WHEN** 名片 JSON 写盘失败
- **THEN** 显示保存失败错误，名片不出现在名片夹，会话不显示为已保存

#### Scenario: Card failure cleans up images
- **WHEN** 图片已写入但名片 JSON 写盘失败
- **THEN** 本次写入的图片被删除，图片目录不残留孤儿文件
