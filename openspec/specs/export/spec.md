# Export Specification

## Purpose
规定联系人导出（Feature 10 / T19）：把一张或多张名片映射为 VCF 3.0 文件，覆盖姓名、公司、职位、手机、办公电话、传真、邮箱与地址，按 vCard 规则转义后经系统文件导出器写出。

## Requirements
### Requirement: VCF export (T19)
系统 SHALL 支持将一张或多张名片导出为 VCF 3.0（vCard）文件，字段映射覆盖姓名、公司、职位、手机、办公电话、传真、邮箱、地址。

#### Scenario: Field mapping
- **WHEN** 导出一张含完整字段的名片
- **THEN** VCF 包含 FN/N、ORG、TITLE、TEL;TYPE=CELL/WORK/FAX、EMAIL、ADR，值正确映射

#### Scenario: Escaping
- **WHEN** 字段值含逗号、分号、换行或反斜杠
- **THEN** VCF 按 vCard 3.0 规则转义（`\,` `\;` `\n` `\\`）

#### Scenario: Multi-card export
- **WHEN** 导出多张名片
- **THEN** 单文件包含多个 `BEGIN:VCARD ... END:VCARD` 块

### Requirement: Export entry
系统 SHALL 提供导出入口，经 `fileExporter` 将 VCF 文件写入用户选择的「文件」位置。

#### Scenario: Export via file exporter
- **WHEN** 用户在详情页触发导出
- **THEN** 出现系统文件保存界面并生成 `.vcf` 文件
