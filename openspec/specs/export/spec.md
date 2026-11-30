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
系统 SHALL 提供导出入口，经 `fileExporter` 将 VCF 文件写入用户选择的「文件」位置。

#### Scenario: Export via file exporter
- **WHEN** 用户在详情页触发导出
- **THEN** 出现系统文件保存界面并生成 `.vcf` 文件
