# Proposal: Revise From Peer Review (Homework 2 Update)

## Why

课程作业2（Update）要求把三份同学互评当作真实用户反馈，用 SDD（OpenSpec）方法修订本工程。三份评审共 15 条，已逐条核实到源码（核实结论见下方「反馈核实与证据」）。核实后的问题归为四类：

1. **启动不可用**：app target 使用 `GENERATE_INFOPLIST_FILE = YES` 且没有任何 `INFOPLIST_KEY_NSCameraUsageDescription`（`CardReplica.xcodeproj/project.pbxproj` 的 Debug/Release 两个 app 配置只有 UILaunchScreen/SceneManifest/CFBundleDisplayName/方向四项），首次点击「拍照识别」即被系统拒绝并崩溃。
2. **数据与状态一致性**：`JSONFileCardRepository.save()` 先改内存再 `persist()`，写盘失败后会话内仍显示已保存、重开丢失；`ScanConfirmView.saveAndDismiss()` 用 `try?` 吞掉 `CardImageStore.save` 失败，卡片可能引用从未落盘的文件；`CardFieldExtractor.merge()` 首值占位后丢弃同字段后续行，`BusinessCard` 只有单值 `mobile/phone`，`VCardBuilder` 只输出单条 TEL，双手机号名片必丢一条；`classify()` 中 `isJobTitle` 先于 `isCompany` 且 `jobTitleTokens` 含 "Financial"，"Summit Financial" 被判成职位，真实职位 "Financial Advisor" 反而丢失。
3. **可用性**：`ScanEntryView.processImage` 在 `@MainActor` 上同步跑完 Vision 全流程，大图长时间停「识别中」且无取消；检测成功（`cardRect != nil`）时直接进确认页，`QuadAdjustView` 只在无框分支出现，有框不可调；`QuadAdjustView` 默认框 `\.defaultCentered` 固定 10% 内缩；名片夹导航栏只有一个扫描入口，缺 CamCard 加号浮层里的「手动输入」路径；旋转 90° 的名片（C45）无自动方向纠正。
4. **证据与区分度**：`docs/` 多处把真机/拍摄场景写成「实际测试通过」而无法提供设备证据；仓库根 `evaluation-report.json` 仍是 40 卡旧口径（`totalCards=40`、`detectedCount=0`），与 README/验证报告引用的 46 卡 CI artifact 不一致；`merge()` 的 `needsReview = confidence < 0.7` 在数据集平均行置信 0.647 的分布下使 46/46 全部标记待复核，失去区分度。

## What Changes

- **data-model**（修改）：`BusinessCard` 增加 `mobile2`、`phone2` 两个槽位（风格与既有 `email2` 一致，含 Codable、`isEmpty`、`searchableFields`、memberwise 初始化器顺序），用于承载第二组手机/办公电话。
- **structured-extraction**（修改）：`merge()` 让第二个同类手机号分别落入 `mobile2`/`phone2`（第三条及以后仍丢弃，保持确定性）；分类顺序改为公司判定（后缀匹配）先于职位判定，`jobTitleTokens` 移除 "Financial"；字段级 `needsReview` 阈值 0.7→0.5，`wasCorrected` 触发保留。
- **confirmation**（修改）：确认页增加「调整识别区域」入口（以检测框为 `initialQuad` 打开现成 `QuadAdjustView`，确认后重跑管线并刷新确认页），检测成功与失败两条路径都可进入；表单支持 `mobile2`/`phone2`。
- **card-capture**（修改）：app target 补 `INFOPLIST_KEY_NSCameraUsageDescription`；导入/拍摄的 Vision 管线移出主线程、异步执行并支持取消，取消后回到可重试状态。
- **ocr**（修改）：四边形裁剪后做 0/90/180/270 四方向 OCR 平均置信投票（快速路径 0° 平均置信 ≥0.6 直接采用），结果带「已自动旋转」标记并供评估器复用。
- **card-detection**（修改）：`detectCardRect` 的 `minimumSize` 0.3→0.15、`minimumAspectRatio`/`maximumAspectRatio` 0.4–2.5→0.3–3.0；`QuadAdjustView` 无 `initialQuad` 时默认框 10% 内缩→2% 内缩（近全图）。
- **card-holder**（修改）：名片夹导航栏增加「+」手动新建入口，复用与扫描校验一致的表单（空白草稿、无图片引用），保存走同一 `CardRepository` 路径。
- **persistence**（修改）：`JSONFileCardRepository` 改为「先持久化成功、再提交内存」，失败原样上抛且内存不变；图片写盘失败时不产生悬空引用（保存无图卡并提示用户）。
- **export**（修改）：`VCardBuilder` 在 `mobile2`/`phone2` 非空时输出第二条 `TEL;TYPE=CELL` / `TEL;TYPE=WORK`。
- **文档诚实化**（不新增 capability）：`docs/验证报告.md`、`docs/黑盒观察记录.md`、`README.md` 的「实际测试通过」改为可追溯口径（CI / 模拟器 / 静态基线），真机未验证项如实标注，并记录已知局限（C29 类 OCR 数字级概率错误、真机验证为空、黑盒基线为静态口径）。

## Capabilities

- **New Capabilities**: 无（本次为对既有能力的修订）
- **Modified Capabilities**: `data-model`、`structured-extraction`、`confirmation`、`card-capture`、`ocr`、`card-detection`、`card-holder`、`persistence`、`export`

## 归档前置（重要）

`structured-extraction`、`confirmation`、`persistence`、`export`、`ocr`、`card-detection`、`card-capture` 这些能力目前只存在于未归档的 W3–W6 变更中（`openspec/specs/` 主规格只有 `app-shell`、`card-holder`、`data-model`）。本变更对它们使用 MODIFIED 增量，语义上依赖「先归档 build-capture-and-ocr → build-field-extraction-and-confirm → build-persistence-and-export」。

因此 `npx openspec validate --all --strict` 与 `openspec archive` 的执行顺序必须是：先归档四个历史变更，再对本变更执行 validate/archive。该顺序约束写入 `tasks.md` 的验证门禁，不在本批（只写文档）内执行。

## 反馈核实与证据

| 反馈 | 核实结论 | 源码证据 |
|---|---|---|
| 评审一1 / R01 拍照崩溃 | 成立 | `project.pbxproj` app target 两个配置仅 `GENERATE_INFOPLIST_FILE = YES`，无 camera 用途描述键 |
| 评审一2 双手机号丢一条 | 成立 | `CardFieldExtractor.merge()` `guard fields[key] == nil else { return }`；`BusinessCard` 仅 `mobile/phone`；`VCardBuilder` 单条 CELL/WORK |
| 评审一3 保存状态不一致 | 成立 | `JSONFileCardRepository.save()` 先写 `storage` 再 `try persist()`；`ScanConfirmView.saveAndDismiss()` `try? imageStore.save` |
| 评审一4 有框不可调 | 成立 | `ScanEntryView.processImage` 在 `cardRect != nil` 时直接 `showConfirm = true`；`QuadAdjustView` 仅 `showManualAdjust` 分支 |
| 评审一5 缺手动录入 | 成立 | `CardHolderView` 工具栏只有 `NavigationLink(ScanEntryView)` |
| R02 大图卡住无取消 | 成立 | `ScanEntryView.processImage` 标注 `@MainActor` 并同步调用 `CardVisionService().process` |
| R03 C45 旋转卡全错 | 成立（缺自动方向纠正） | 管线只有 `cardRect` 检测 + 透视矫正，方向仅靠确认页手动「旋转矫正 90°」 |
| R04 C37 公司/职位错位 | 成立 | `classify()` 中 `isJobTitle` 先于 `isCompany`；`jobTitleTokens` 含 "Financial"；`companySuffixesEn` 亦含 "Financial" |
| R05 C29 数字级 OCR 错误 | 成立（概率性） | 提取层无数字级校验，仅有置信度复核兜底 |
| 评审三1 基线非实测 | 成立 | `docs/验证报告.md` 多处「实际测试通过」无设备证据 |
| 评审三2 检测 40/46 失败 + 默认 10% 内缩 | 成立 | `detectCardRect` `minimumSize = 0.3`、aspect 0.4–2.5；`NormalizedQuad.defaultCentered` 四角 0.1/0.9 |
| 评审三3 相机场景无设备证据 | 成立 | 同上，真机条目与 CI 结果混写 |
| 评审三4 report 口径过期 | 成立 | 仓库根 `evaluation-report.json`：`totalCards=40`、`detectedCount=0`；README 引用 46 卡 artifact |
| 评审三5 needsReview 全量标记 | 成立 | `merge()` `confidence < 0.7`；旧报告 `averageLineConfidence=0.6467`、`cardsFlaggedForReview=40/40` |

## Impact

- 依赖 46 张数据集做回归：`CardDatasetEvaluator` 需同步走方向纠正与新的卡片级复核口径，CI 输出作为唯一数字口径来源。
- `BusinessCard` 新增字段属 Codable 结构变更：缺省解码要求旧 `cards.json` 仍可读（新增字段有默认值即可兼容）。
- UI 变更集中在 `ScanEntryView`、`ScanConfirmView`、`CardHolderView`、`QuadAdjustView`；新增 UI 测试场景沿用既有 `-uiTest*` 注入模式。
- 所有构建/测试结论只能来自 GitHub Actions macOS runner；本机（Windows，无 Swift 工具链）仅做静态自查与代码审查。

## Out of Scope

- C29 类 OCR 数字级概率错误的算法级修复（仅以字段级复核 + 已知局限记录兜底）
- 云端 OCR、联网 API（黑盒复刻红线，Vision 终锁不变）
- 真机拍摄实测（本机与 CI 均无物理设备，按「未在真机验证」如实标注）
- 写入系统通讯录（Contacts framework）与导出格式扩展（保留 VCF 3.0）
- 历史四个变更的归档动作本身（由实验室/CI 按前置顺序执行）

## 15 条反馈 → 任务对应清单

| # | 来源 | 反馈摘要 | 任务 |
|---|---|---|---|
| 1 | 评审一1 | 首次拍照崩溃（缺 NSCameraUsageDescription） | 2.1 |
| 2 | 评审一2 | 双手机号只保留第一条（提取/模型/VCF） | 4.1 |
| 3 | 评审一3 | JSON 写失败仍显示已保存；图片失败被吞产生悬空引用 | 2.2、2.3、2.4 |
| 4 | 评审一4 | 有框不可调（QuadAdjustView 只在无框分支） | 5.1 |
| 5 | 评审一5 | 缺手动录入入口 | 5.3 |
| 6 | 评审二R01 | 拍照崩溃（同第 1 条） | 2.1 |
| 7 | 评审二R02 | 大图长期「识别中」且无取消 | 3.1 |
| 8 | 评审二R03 | 旋转 90° 卡（C45）全错，缺自动方向纠正 | 3.2、3.3 |
| 9 | 评审二R04 | C37「Summit Financial」被判职位，company 空 | 4.2 |
| 10 | 评审二R05 | C29 数字级 OCR 概率错误，需复核兜底 | 4.3、6.4 |
| 11 | 评审三1 | 黑盒基线非 CamCard 8.65.0 实测 | 6.1、6.2 |
| 12 | 评审三2 | 检测 40/46 失败强制手选；默认框 10% 内缩 | 5.2 |
| 13 | 评审三3 | 相机权限/实拍场景无设备证据却标通过 | 6.1 |
| 14 | 评审三4 | 仓库 evaluation-report.json 旧口径与文档不一致 | 6.3、（批次 7 回填） |
| 15 | 评审三5 | needsReview 0.7 使 46/46 全标记，失去区分度 | 4.3 |
