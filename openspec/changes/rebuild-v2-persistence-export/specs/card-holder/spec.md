# Card Holder Specification (Delta)

## Purpose
R8 增量：把手动建卡入口在 UI 上落地，与扫描入口并列。

## MODIFIED Requirements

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
