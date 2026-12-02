# card-detail Specification

## Purpose
规定名片详情能力（Feature 7 / Feature 8）：展示全部结构化字段与标签，支持编辑并持久化保存、标签增删与备注展示，以及经确认后删除名片并刷新列表。

## Requirements

### Requirement: Detail shows all fields
详情页 SHALL 展示当前名片的全部结构化字段（姓名/公司/职位/部门/手机/手机2/电话/电话2/传真/邮箱/邮箱2/网址/地址/备注），空字段显示占位符「—」，并展示名片标签。

#### Scenario: All fields visible
- **WHEN** 用户打开一张含多个字段的名片
- **THEN** 详情页逐字段显示标签与值，空字段显示「—」

#### Scenario: Tags visible
- **WHEN** 名片带有标签
- **THEN** 详情页以标签胶囊展示这些标签

### Requirement: Edit and save
详情页 SHALL 提供编辑入口，允许修改全部结构化字段并保存到同一 `CardRepository`；保存成功 SHALL 刷新详情与列表，取消 SHALL 丢弃未保存的修改。

#### Scenario: Manual edit persists
- **WHEN** 用户进入编辑态修改部门并保存
- **THEN** 详情页显示新值，返回列表再进入详情仍为新值

#### Scenario: Cancel edit discards
- **WHEN** 用户修改字段后取消
- **THEN** 详情页保持修改前的值

#### Scenario: Empty card rejected
- **WHEN** 姓名与公司均为空时点击保存修改
- **THEN** 保存被拒绝并提示，仓库不写入

### Requirement: Tags and notes
详情页 SHALL 允许添加与移除标签，并展示备注；标签修改 SHALL 立即持久化。

#### Scenario: Add tag
- **WHEN** 用户输入标签并点击添加
- **THEN** 新标签出现在标签区并写入仓库

#### Scenario: Remove tag
- **WHEN** 用户点击某个标签的移除按钮
- **THEN** 该标签从详情页与仓库中移除

### Requirement: Delete card
详情页 SHALL 提供删除入口，经确认后从仓库删除名片并使列表刷新。

#### Scenario: Confirm delete
- **WHEN** 用户点击删除并确认
- **THEN** 名片从仓库删除，返回名片夹后不再显示

#### Scenario: Cancel delete
- **WHEN** 用户在删除确认中选择取消
- **THEN** 名片保持存在，详情页不关闭
