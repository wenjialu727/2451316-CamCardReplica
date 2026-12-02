# 术语表（Glossary）

> 面向 W5 及后续实现与评审的统一术语。领域名词与代码命名保持一致。

| 术语 | 含义 | 代码/文件 |
|---|---|---|
| 黑盒复刻 | 只观察 CamCard 可观察行为进行 100% 复刻，不获取源码/逆向/复制算法与资源 | docs/spec.md |
| 名片夹 | 名片列表首页（Feature 1），含空态、搜索、扫描入口 | CardHolderView / CardHolderViewModel |
| 名片 | 结构化联系人记录，含 15 个字段 + 两个图片文件名引用 | BusinessCard |
| 名片仓库 | 名片数据的访问契约与实现（fetchAll/fetch/save/delete/search/cards(taggedWith:)） | CardRepository |
| 内存仓库 | 仅内存保存、插入序稳定的 actor 实现，用于单测与 UI 测试注入 | InMemoryCardRepository |
| 文件仓库 | Codable JSON 持久化实现（原子写 + 损坏回退），App 默认注入（W5，T18） | JSONFileCardRepository |
| 名片视觉管线 | 区域检测 → 透视矫正 → OCR 三步，CGImage 双平台 | CardVisionService |
| OCR 中间态 | 行级原始识别输出（文本/置信度/归一化框），保留供误差分析 | OcrResult |
| 结构化字段提取 | 将 OCR 行归类为名片字段（含不编造红线、多电话分桶、词典纠错） | CardFieldExtractor |
| 提取结果 | 结构化字段 + 来源行/置信度 + 未归类行 + 警告 | FieldExtractionResult / ExtractedValue |
| 人工校验 | 保存前必须经用户确认修正（Human-in-the-Loop） | ScanConfirmViewModel / ScanConfirmView |
| 待复核字段 | 低置信度或经词典纠错的字段，确认页高亮 | needsReview |
| 确定性功能 | UI/导航/状态/持久化/编辑/删除/搜索/标签/导出，须 100% 过 T01–T21 | docs/reference-test-suite.md |
| 概率性功能 | OCR 与字段识别，用固定数据集 + Ground Truth 做字段级评估 | docs/验证报告.md §5 |
| 字段召回 | 某字段 GT 非空样本中被正确命中的比例 | FieldStat / evaluation-report.json |
| 参考测试套件 | 作业定义的 T01–T21 可执行验收场景（T21 为 W6 新增端到端旅程） | docs/reference-test-suite.md |
| Ground Truth | 46 张合成名片的字段级标准答案 | dataset/ground_truth.json |
| vCard / VCF | 联系人交换格式；导出实现（Feature 10，VCF 3.0） | VCardBuilder |
| SDD | 规格驱动开发：提案 → 应用 → 归档，Delta 合并主规格 | openspec/ |
| 六维度等价 | UI/交互/状态/数据/异常/工作流六方面行为等价 | docs/spec.md §1 |
