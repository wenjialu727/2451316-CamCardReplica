# Export Specification (Delta)

## Purpose
R8 增量：导出入口落地为列表工具栏 + 文本预览 + 分享，覆盖 T19。

## MODIFIED Requirements

### Requirement: Export entry
名片夹 SHALL 在工具栏提供「导出」入口（`exportButton`），点击打开导出预览：按 displayName 升序拼接全部名片的 VCF 3.0 文本，显示「共 N 张」、可滚动且可选择复制的完整文本、分享动作（`ShareLink`）与关闭按钮。系统 SHALL NOT 写入系统通讯录；T19 仅要求文本与分享。

#### Scenario: Open export sheet
- **WHEN** 用户点击导出入口
- **THEN** 打开导出预览并显示名片张数

#### Scenario: Export via file exporter
- **WHEN** 用户在导出预览点击分享动作
- **THEN** 系统分享面板出现，可将 `.vcf` 文本经「存储到文件」写出

#### Scenario: Multi-card text preview
- **WHEN** 名片夹有多张名片
- **THEN** 预览文本包含多个 `BEGIN:VCARD ... END:VCARD` 块，顺序为 displayName 升序

#### Scenario: Close returns to holder
- **WHEN** 用户在导出预览点击关闭
- **THEN** 返回名片夹列表
