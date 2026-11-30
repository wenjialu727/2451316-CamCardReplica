# OpenSpec 主干补全与历史归档记录

批次 12.1，执行日期 2026-11-30。本文件记录 `openspec/specs/` 从 3 个 capability 补全到 10 个、
四个历史变更以 `--skip-specs` 归档的依据与结果。

## 1. 为什么主干缺少 7 个 capability

`openspec/specs/` 长期只有 `app-shell`、`card-holder`、`data-model` 三个 capability。
原因是四个历史变更（`build-card-holder-skeleton`、`build-capture-and-ocr`、
`build-field-extraction-and-confirm`、`build-persistence-and-export`）从未执行 `openspec archive`，
而 W2–W5 期间只把其中三个 capability 人工合并进主干；其余七个 capability
（`card-capture`、`card-detection`、`ocr`、`confirmation`、`structured-extraction`、
`persistence`、`export`）的 delta 一直留在 `openspec/changes/<change>/specs/` 下，主干没有落点。

批次 12 的 `validate --all --strict` INFO 已暴露这一点：
`card-capture: target spec does not exist; only ADDED requirements are allowed for new specs`
（覆盖上述七个 capability），以及 `app-shell` / `card-holder` / `data-model` 的
`ADDED failed for header ... already exists`。

## 2. 为什么四个历史变更用 `--skip-specs` 归档

主干这三个 spec 是人工合并后的**演进版**，比历史 delta 更新：

- `app-shell` 多「iPhone 和 iPad」与 `Normal launch stays empty` scenario；
- `card-holder` 的 Search 多 `department`、`fax`；
- `data-model` 的 BusinessCard record 多 `department`、`fax`、`email2`。

若正常归档，`archive` 会重放 delta 的 ADDED 段，要么报 `already exists` 失败，要么把主干覆盖回旧版、
丢掉上述字段。因此四个变更一律用 `--skip-specs`：只做「移入 archive + 留档」，不重放 spec。
缺口由批次 12.1 的脚本从 delta 的 ADDED 段逐字复制补齐，主干保持演进版不回退。

## 3. 归档时 tasks 完成数与 `-y` 继续的理由

| 变更 | 归档时 tasks | 处理 |
| --- | --- | --- |
| `build-card-holder-skeleton` | 17/23 | `-y` 继续 |
| `build-capture-and-ocr` | 12/19 | `-y` 继续 |
| `build-field-extraction-and-confirm` | 15/21 | `-y` 继续 |
| `build-persistence-and-export` | 18/20 | `-y` 继续 |

理由：这些未勾项多为「实验室/CI 待回填」「真机待验证」类条目，功能实现与 CI 证据已在 W2–W6 完成
（见 `docs/验证报告.md`）。变更内容已人工合并进主干且 CI 全绿，归档目的是把历史变更移出 active
状态、补全主干 spec 结构，不应被遗留的待验证勾选项阻塞。CLI 在 `-y` 下显式打印
`Warning: N incomplete task(s) found. Continuing due to --yes flag.`，本记录即该提示的书面依据。

## 4. 同名异义 `Codable persistence contract` 与跳过的 `BusinessCard department and fax fields`

- 主干 `data-model` 的 `Codable persistence contract` 指 **BusinessCard** 的 Codable 契约；
  `build-capture-and-ocr` 的 data-model delta 里同名 requirement 指 **OcrResult** 的 Codable 契约。
  两者同名不同义，补进主干会直接撞名，因此**跳过 OcrResult 版**。OcrResult 的 Codable/Sendable
  能力由实现与 `OcrResultTests` 承载，不写进主干 spec 文本，以免与 BusinessCard 契约混淆。
- `BusinessCard department and fax fields` 未补：主干 `BusinessCard record` 已明确包含
  `department`、`fax`、`email2`，补进去属同义重复。

## 5. 归档后 capability 与 requirement 清单

| capability | requirement 数 | 来源 |
| --- | --- | --- |
| `app-shell` | 2 | 主干原有 |
| `card-holder` | 6 | 主干原有 |
| `data-model` | 8 | 主干 5 + 追加 3（OcrResult intermediate state / Line-level confidence / ExtractedField intermediate model） |
| `card-capture` | 4 | `build-capture-and-ocr` delta |
| `card-detection` | 3 | `build-capture-and-ocr` delta |
| `ocr` | 3 | 同上 |
| `confirmation` | 5 | `build-field-extraction-and-confirm` delta |
| `structured-extraction` | 6 | 同上 |
| `persistence` | 4 | `build-persistence-and-export` delta |
| `export` | 2 | 同上 |
| **合计** | **43** | |

批次 12.1 文档 2.5 写「合计 42」，但同句逐项列举之和为 43；实测逐 capability 与列举完全一致，
以 43 为准，42 记为文档笔误。

## 6. 验证证据

- `openspec validate --all --strict` → 批次 12.1 归档四个历史变更后 `Totals: 11 passed, 0 failed (11 items)`，exit 0。
- `openspec list` → active 空；archive 下五个变更（批次 12.1 四个历史 + 批次 13 `2026-11-30-revise-from-peer-review`）。批次 13 归档后 `validate --all --strict` 输出 `Totals: 10 passed, 0 failed (10 items)`，exit 0。
- 7 个新建 spec 与 data-model 追加 3 块，共 30 条 requirement 与源 delta 字节级比对：一致 30 / 差异 0。
- 四个 Purpose 原本不足 50 字符被 strict 拒绝，已按批次 12.1 更新的四句替换后通过
  （card-capture 76、card-detection 98、persistence 98、export 101 字符）。
