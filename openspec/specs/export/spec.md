# Export Specification

## Purpose
规定联系人导出（Feature 10 / T19）：把一张或多张名片映射为 VCF 3.0 文件，覆盖姓名、公司、职位、手机、办公电话、传真、邮箱与地址，按 vCard 规则转义后经系统文件导出器写出。

## Requirements

### Requirement: VCF export (T19)
系统 SHALL 支持将一张或多张名片导出为 VCF 3.0（vCard）文件，字段映射覆盖姓名、公司、职位、手机（含第二手机）、办公电话（含第二办公电话）、传真、邮箱（含第二邮箱）、地址。

#### Scenario: Field mapping
- **WHEN** 导出一张含完整字段的名片
- **THEN** VCF 包含 FN/N、ORG、TITLE、TEL;TYPE=CELL/WORK/FAX、EMAIL、ADR，值正确映射

#### Scenario: Two mobile numbers exported
- **WHEN** 名片同时有 mobile 与 mobile2
- **THEN** VCF 输出两条 `TEL;TYPE=CELL`，顺序为先 mobile 后 mobile2

#### Scenario: Two office numbers exported
- **WHEN** 名片同时有 phone 与 phone2
- **THEN** VCF 输出两条 `TEL;TYPE=WORK`，顺序为先 phone 后 phone2

#### Scenario: Escaping
- **WHEN** 字段值含逗号、分号、换行或反斜杠
- **THEN** VCF 按 vCard 3.0 规则转义（`\,` `\;` `\n` `\\`）

#### Scenario: Multi-card export
- **WHEN** 导出多张名片
- **THEN** 单文件包含多个 `BEGIN:VCARD ... END:VCARD` 块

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
