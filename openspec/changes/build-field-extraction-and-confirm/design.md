# Design: Field Extraction & Confirmation

## Context

- 输入：`OcrResult`（行级文本 + 置信度 + 归一化框，W3 契约）。
- 输出：`FieldExtractionResult`（结构化字段 + 来源行 + 置信度 + needsReview + unmatched + warnings）与 `BusinessCard`（组装结果）。
- 红线（spec 5.5 / T09）：无法可靠确定的字段 SHALL 返回空，不得推断或编造。
- 中间态暴露（spec 5.5）：原始 OCR → 结构化字段 → 人工修正 → 最终联系人，四级可见。

## Extraction pipeline

对每行（先做 OCR 噪声前缀清洗，如「口口」「ao」「c0」），按顺序执行确定性分类：

1. **标签剥离**：行首匹配中/英字段标签（姓名/公司/职位/部门/手机/电话/传真/邮箱/网址/地址/备注 及 Tel/Email/Fax/…），剩余部分为值；无分隔符（手机+86-…）同样支持。
2. **值形态**：邮箱正则 → email；网址正则（www./https:///裸域名）→ website；电话形态按国家/网络规则分桶：`+86/1[3-9]` → mobile，`0\d{2,3}-…` → phone，传真仅由标签决定（T10），国际号码按数据集 GT 观察约定（+1-555/+44-20/+886-2/9/+852 → mobile，+49-30 → phone）并留默认 mobile 兜底。
3. **语义关键词**：职位词表 → jobTitle；地址特征（省市路街/Street/Austin, TX 等）→ address；部门后缀（中心/部/处/组/室，排除公司与地址特征）→ department；公司后缀词表（中文/英文）→ company；人名形态（2–4 汉字、中英双语、2–3 个首字母大写英文词）→ name；≤2 字符 Logo 残片 → 丢弃。
4. **消歧**：公司简称 Logo 行（华诚/晨光/蓝海…白名单）不得占用姓名槽位；首个非空分类胜出，后续同字段行不覆盖。
5. **纠错**：短语级词典（仅替换完整短语，不做全局字符替换）；email 去除 @ 两侧多余空白；手机/电话/传真值清洗连续空白与冒号。每次修正写入 warnings 并置该字段 needsReview。

## Confirmation flow

```
ScanEntryView ──(Vision 管线)──> CardScanPipelineResult
      │
      └── CardFieldExtractor.extract ──> FieldExtractionResult
      │
      └── navigationDestination ──> ScanConfirmView
            ├─ 原图/矫正缩略 + 待复核数 + 原始 OCR 折叠（T07）
            ├─ 逐字段可编辑 + 来源行/置信度 + needsReview 高亮（T08/T11）
            ├─ 未归类行展示（透明兜底）
            └─ 保存 → ScanConfirmViewModel.save()（T11）
                  ├─ 空名片（无姓名且无公司）拒绝保存
                  └─ 成功 → 弹回名片夹（ConfirmView dismiss + ScanEntry dismiss）
```

- `ScanConfirmViewModel`（CardCore，可单测）：草稿字段、canSave、save() 仅成功才置 saved；repository 为 `any CardRepository` 注入。
- 取消路径不触达 repository（无副作用）。

## Determinism & testability

- 提取器无随机、无系统时钟依赖；输入同则输出同（单测可复现）。
- 测试矩阵：T08（中文/双语/英文/竖版/无标签行）、T09（缺字段为空、空 OCR）、T10（三电话分桶、无分隔符标签）、词典纠错（中文形近字/英文人名/噪声前缀/email 空格）、40 张 GT 完美 OCR 回归（提取器自身不丢字段，与 OCR 误差解耦）。
- 评估器扩展输出双口径召回（summary.fieldRecall=OCR-only，summary.extraction=提取后），同一 normalize 匹配规则，CI 持续跑并回填验证报告。

## Risks

- 词典白名单有限：未覆盖的形近字错误仍会漏出（诚实标记，不猜测）。
- 公司简称 vs 姓名消歧依赖白名单 + 长度阈值：极端个案可能误判，needsReview 与确认页提供人工兜底。
- 真机拍摄（实拍低照度/透视）仍是唯一设备缺口，规则在真机 pass 时按实测增量校准。
