# 参考测试套件（Reference Test Suite）T01–T21

> 依据：Homework1 作业文档第 17 节（Redesigned Reference Test Suite）。
> 判定：确定性场景在复刻应用上 100% 通过；概率性场景（OCR/字段识别）按固定数据集 + Ground Truth 做字段级评估（见 5.4/5.5 与 dataset/）。
> 实现状态图例：`[已实现]` 表示本工程已落地并有自动化测试或实测证据；`[人工]` 表示需模拟器或真机人工执行。T21 为 W6 新增的端到端旅程场景。
> 本文档为参考测试套件（设计期）记录；现行自动化覆盖（用例名 / 覆盖 / 未覆盖）以 `docs/规格测试追踪表.md` 为准，避免两份文档再次漂移。单测共 CardCore 186 + CardVision 11 = 197，UI 用例 20 条（以 `UITests/CardReplicaUITests.swift` 为准）。

## T01 — 首次启动（First Launch）

- **GIVEN** 全新安装的应用
- **WHEN** 首次启动进入名片夹
- **THEN** 显示正确的空态，且无任何名片条目
- 实现：`CardReplicaUITests.testFirstLaunchShowsEmptyState` [已实现]
- 关联：Feature 1

## T02 — 进入扫描（Enter Scanner）

- **GIVEN** 名片夹首页
- **WHEN** 点击扫描入口
- **THEN** 进入扫描页面（相机预览或相册导入入口），且可返回
- 实现：`CardReplicaUITests.testScanEntryNavigatesAndBack` [已实现]
- 关联：Feature 2

## T03 — 权限（Permission）

- **GIVEN** 首次请求相机/相册权限
- **WHEN** 用户允许 / 拒绝
- **THEN** 允许则进入拍摄/导入流程；拒绝则显示可理解的提示且流程可恢复
- 实现：`CardReplicaUITests.testCameraPermissionDeniedShowsSettingsGuidance`（拒绝 → 设置引导）[已实现]；允许路径由 `testCapturedPhotoReachesDraftAndReturns` 覆盖。相册权限拒绝未覆盖：PhotosPicker 为系统限选，无应用侧拒绝弹窗可测；真实相机权限弹窗未真机验证
- 关联：Feature 2

## T04 — 拍摄（Capture）

- **GIVEN** 相机预览就绪
- **WHEN** 拍摄标准名片并确认
- **THEN** 正确进入识别工作流（区域检测 → 矫正 → OCR），且支持重拍/取消
- 实现：`CardReplicaUITests.testCapturedPhotoReachesDraftAndReturns`（假相机：快门 → 使用照片 → 草稿 → 重拍）[已实现]；真机相机/实拍未验证
- 关联：Feature 2/3

## T05 — 导入（Import）

- **GIVEN** 名片夹首页扫描入口
- **WHEN** 从相册导入名片图片
- **THEN** 正确进入识别工作流，原图可预览
- 实现：`CardReplicaUITests.testStubbedImportReachesDraftAndReturns` [已实现]
- 关联：Feature 2

## T06 — 名片区域检测（Card Boundary Detection）

- **GIVEN** 倾斜/透视名片图像
- **WHEN** 进入识别工作流
- **THEN** 正确检测并可视化名片区域
- 实现：`CardReplicaUITests.testDetectedQuadShowsOverlayAndCorrects` + `testDetectionMissContinuesWithWholeImage`（T06b）；`DetectedQuadAcceptanceTests.*` + 46 卡数据集评估（C41–C46 全部检出）[已实现]
- 关联：Feature 3

## T07 — OCR（Raw OCR Text）

- **GIVEN** 标准测试卡（dataset/）
- **WHEN** 执行 OCR
- **THEN** 产生原始 OCR 文本并被保留（中间态可见/可导出）
- 实现：`OcrResultTests.*` + `CardVisionTests.TextRecognitionTests.*` + 46 卡数据集评估（`CardDatasetEvaluator`）[已实现]；中间态数据结构见 spec.md 5.4
- 关联：Feature 4

## T08 — 结构化提取（Structured Extraction）

- **GIVEN** OCR 文本
- **WHEN** 执行字段提取
- **THEN** name、company、jobTitle、mobile、phone、email、website、address 等字段正确归类
- 实现：`CardFieldExtractorTests.testT08_*`、`ExtractionRuleTests.*` [已实现]
- 关联：Feature 5

## T09 — 缺字段（Missing Field）

- **GIVEN** 名片上无网址
- **WHEN** 完成字段提取
- **THEN** 系统不得编造网址（website 为空）
- 实现：`CardFieldExtractorTests.testT09_*`、`NoFabricationTests.*`、`BusinessCardTests.testMissingFieldsStayEmptyThroughCodable` [已实现]
- 关联：Feature 5（红线）

## T10 — 多电话（Multiple Phones）

- **GIVEN** 名片同时含手机/办公/传真
- **WHEN** 完成字段提取
- **THEN** 按规格区分 mobile / phone / fax，不互相覆盖
- 实现：`CardFieldExtractorTests.testT10_*`、`MultiPhoneTests.*` [已实现]
- 关联：Feature 5

## T11 — 人工修正（Manual Correction）

- **GIVEN** 识别结果有误字段
- **WHEN** 用户修改并确认
- **THEN** 修改后的结果被正确保存
- 实现：`CardReplicaUITests.testConfirmFieldsPrefillFromExtraction` + `testManualCorrectionAndSaveAppearsInHolder`、`ScanConfirmViewModelSaveTests.*`、`CardDetailViewModelTests.testManualCorrectionPersistsEdit` [已实现]
- 关联：Feature 6/7

## T12 — 保存（Save）

- **GIVEN** 确认后的结构化名片
- **WHEN** 保存并返回名片夹
- **THEN** 新名片立即出现在列表
- 实现：`CardReplicaUITests.testManualCorrectionAndSaveAppearsInHolder`、`CardHolderViewModelTests.testAddCardAppearsInListImmediately` [已实现]
- 关联：Feature 1/7

## T13 — 详情（Detail）

- **GIVEN** 名片夹中的名片
- **WHEN** 打开名片
- **THEN** 所有已保存字段正确显示
- 实现：`CardReplicaUITests.testDetailShowsAllFields` + `CardDetailViewModelTests.testInitialStateShowsCardFields` [已实现]
- 关联：Feature 7

## T14 — 编辑（Edit）

- **GIVEN** 名片详情页
- **WHEN** 编辑姓名或公司并保存
- **THEN** UI 与存储数据同步更新
- 实现：`CardReplicaUITests.testEditPersistsAndReopens` + `CardDetailViewModelTests.testEditUpdatesCardAndRepository` [已实现]
- 关联：Feature 7

## T15 — 搜索（Search）

- **GIVEN** 名片夹内有数据
- **WHEN** 按姓名/公司/职位/电话/邮箱搜索
- **THEN** 返回正确名片
- 实现：`CardReplicaUITests.testSearchFindsByNameAndCompany` + `CardSearchTests.*`、`CardHolderViewModelTests.testSearchFiltersCards` [已实现]
- 关联：Feature 8

## T16 — 标签（Tag）

- **GIVEN** 已创建标签并给名片打标签
- **WHEN** 按标签过滤
- **THEN** 返回正确的名片集合；删除标签后不再可用
- 实现：`CardReplicaUITests.testTagChipFiltersList`、`CardRepositoryTests.testCardsTaggedFilter` / `testCardsTaggedIsCaseInsensitive` / `testRemoveTagFromAllCards`、`CardDetailViewModelTests.testAddTagIsUniqueAndTrimmed` / `testRemoveTagCaseInsensitive` [已实现]
- 关联：Feature 8

## T17 — 删除（Delete）

- **GIVEN** 名片夹内有数据
- **WHEN** 删除名片
- **THEN** 名片从列表消失
- 实现：`CardReplicaUITests.testDeleteRemovesCardFromHolder` + `CardDetailViewModelTests.testDeleteCard`、`CardHolderViewModelTests.testDeleteCardRemovesFromList` [已实现]
- 关联：Feature 1/7

## T18 — 持久化（Persistence）

- **GIVEN** 已保存名片与修正数据
- **WHEN** 杀进程后重新启动
- **THEN** 名片、原图引用、修正字段、标签、备注均保留
- 实现：`RepositoryTests.*`（原子写/损坏回退 `.corrupted`/旧格式解码/图片清理）+ `CardImageStoreTests.*` + `CardReplicaUITests.testPersistedCardSurvivesRelaunch`（杀进程重开，唯一 UI 用例）[已实现]
- 关联：Feature 9

## T19 — 导出（Export）

- **GIVEN** 名片详情/列表
- **WHEN** 导出到系统通讯录或 VCF
- **THEN** 姓名、公司、职位、电话、邮箱、地址映射正确
- 实现：`VCardBuilderTests.*`（字段映射/转义/多卡）+ `ExportOrderingTests.*` + `CardReplicaUITests.testExportProducesVCardText`（唯一 UI 用例）[已实现]
- 关联：Feature 10

## T20 — 异常处理（Exception Handling）

- **GIVEN** 各流程入口
- **WHEN** 取消、返回、权限拒绝、识别失败、空字段等异常路径出现
- **THEN** 行为符合规格且可恢复
- 实现：取消/返回/空态/识别失败/权限弹窗均已接入并有测试覆盖（`testScanEntryNavigatesAndBack`、`testCancelAfterCaptureLeavesNoResidualState`（T20a）、`testCancelQuadAdjustKeepsDetectedQuad`（T20b）、`testCameraPermissionDeniedShowsSettingsGuidance`、`testDetectionMissContinuesWithWholeImage`；空/非法字段由 `CardFieldValidationTests.*` 与 `CardDetailViewModelTests.testCanSaveDraftRejectsEmptyCard` 覆盖）[已实现]
- 关联：全局

## T21 — 端到端旅程（End-to-End Journey）

- **GIVEN** 名片夹内有数据（W6 新增）
- **WHEN** 依次执行保存新名片 → 编辑 → 打标签 → 导出 → 删除
- **THEN** 五步全部生效且数据一致：保存后列表出现、编辑持久化、标签可过滤、导出入口可用、删除后消失
- 实现：**未覆盖（v2 未保留独立端到端用例）**：`testFullUserJourney` 在 v2 重构中已不存在，链路由 T12–T19 用例分段覆盖；按本批纪律不新增用例凑数。现行覆盖口径见 `docs/规格测试追踪表.md`
- 关联：Feature 1/7/8/9/10

---

## 汇总

| 套件 | 场景数 | 当前状态 |
|---|---|---|
| 确定性场景（UI/导航/状态/编辑/删除/搜索/标签/导出/持久化/异常/端到端旅程） | T01–T06、T11–T21 | 已建自动化测试；持久化/导出/相机/实拍项均已实现，CI 覆盖构建、单测、数据集与模拟器 UI 测试，**真机相机与实拍链路未验证** |
| 概率性场景（OCR/字段提取） | T07–T10 | 已实现（CardFieldExtractor + 46 张数据集实测），见 docs/验证报告.md §5 |

最终要求：**T01–T20 确定性参考测试场景在 v2 现行套件下均有对应用例**（T21 端到端旅程在 v2 由分段用例覆盖、无独立用例；真机相机与实拍检测链路待实验室/真机复核）。
