# Card Holder Specification (Delta)

## Purpose
ADDED 增量契约：名片夹提供与扫描并列的手动新建入口（评审一5）。

## ADDED Requirements

### Requirement: Manual card creation entry
名片夹 SHALL 在导航栏「+」入口中提供「手动输入」路径，与「扫描名片」并列；手动输入 SHALL 打开与识别确认页一致的可编辑字段表单（空白草稿、无图片引用），保存走同一 `CardRepository` 路径，并在返回列表后立即可见。

#### Scenario: Create card manually
- **WHEN** 用户在名片夹点击「+ → 手动输入」，填写姓名与公司后保存
- **THEN** 名片写入仓库并立即出现在名片夹列表

#### Scenario: Empty manual draft rejected
- **WHEN** 手动输入表单中姓名与公司均为空时点击保存
- **THEN** 保存被拒绝并给出提示，名片夹无新增

#### Scenario: Manual card has no image reference
- **WHEN** 手动新建的名片保存成功
- **THEN** 该名片的 originalImageFileName 与 processedImageFileName 均为 nil，详情页不显示图片占位错误

#### Scenario: Scan entry still reachable
- **WHEN** 名片夹显示「+」入口
- **THEN** 「扫描名片」路径仍可进入扫描页，原有扫描工作流不受影响
