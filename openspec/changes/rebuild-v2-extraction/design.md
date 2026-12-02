# Design

## 规则协议
`ExtractionRule` 是 `Sendable` 协议，`match(line:confidence:) -> RuleMatch?`；`RuleMatch` 只带 `field` 与 `value`。`CardFieldExtractor` 持有一个固定顺序的规则数组，首个非 nil 命中即停，与旧实现的分类顺序逐条对应。

## 为什么保留「先纠错后分类」
词典纠错必须发生在分类之前，否则「技术总脂」无法被职位词表识别。纠错前的原始行写入 `rawLine`，`corrected` 只由 `Normalization.applyCorrections` 置真。

## 溯源检查
- `sourceLineIndex` 是 `OcrResult.lines` 的原始下标；空行被跳过但不重新编号。
- 比较口径：小写、去空白、去值归一化会改写的分隔符（`-`、`:`、`：`），否则电话号码的「空格 → 连字符」会被误判为虚构。
- 找不到且未纠错 → 值不写字段，进 `untraceable` 并追加 warning。
- 该比较函数同时被评估器使用，保证 `fabricated` 与抽取器口径一致。

## 多号码槽位
`mobile / mobile2 / phone / phone2 / fax` 五槽不变；同类第三个值被丢弃并记 warning，不覆盖已有值。传真由标签决定，不参与 mobile/phone 的形状推断。

## 评估器
`fabricated` 累加每卡「未纠错且不可溯源」的字段数；`fabricatedCards` 只记卡 id 与字段名。基线报告没有该字段时按 0 处理，不报错。

## 不变的部分
`normalize`（评估器）、GT 比较、召回定义、`CardVisionService`、`OcrImagePreparation`、UI 全部保持原样。
