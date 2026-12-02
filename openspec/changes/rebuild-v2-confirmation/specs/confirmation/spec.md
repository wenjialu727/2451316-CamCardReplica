# Confirmation Specification (Delta)

## Purpose
R6 增量：把抽取结果接到可编辑确认页，保存成功由逐层 state 回调返回列表并刷新，取消不写；图片写盘失败只置空引用并提示，卡片写盘失败删除已写图片、不留孤儿文件。

## MODIFIED Requirements

### Requirement: Review-then-save flow
扫描流程 SHALL 为「识别 → 确认 → 保存」：识别与提取完成后进入确认页，仅当用户点击保存时，组装后的名片才写入仓库；取消不得产生任何写入副作用。保存成功后 SHALL 由确认页 → 草稿 → 入口 → 列表逐层 state 回调收起并刷新名片夹，使新卡立即可见（T12）。

#### Scenario: Cancel discards nothing
- **WHEN** 用户进入确认页后点击取消
- **THEN** 仓库中不出现新名片，识别/提取中间态被丢弃

#### Scenario: Saved card returns to holder
- **WHEN** 用户点击保存且卡片写入成功
- **THEN** 逐层返回名片夹并刷新列表，新名片立即可见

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
