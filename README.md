# 2451316-CamCardReplica

100% 黑盒复刻 CamCard（名片全能王）「名片数字化与联系人管理」功能切片 —— SDD + TRAE 规格驱动开发（移动应用开发课程作业1）。

## 作业与交付说明

- 课程：移动应用开发 42040101（同济大学 2026-2027 第 1 学期）
- 作业：Homework1 — 100% Black-Box Replication of a CamCard Feature Slice Using SDD + TRAE
- 截止：2026/11/8 23:59
- 提交：Canvas 一份上传文件（按 2451316-xxx 命名，本目录即最终打包根目录）

## 目录结构

| 路径 | 内容 |
|---|---|
| `AGENTS.md` | **Codex / AI 助手无缝衔接手册（第一入口）**：项目定位、已完成状态（W1–W6）、工程约定、本机环境、命令手册、常见坑 |
| `PROJECT_RULES.md` | 工程规则（黑盒红线、SDD 纪律、核心库边界） |
| `docs/spec.md` | 项目主规格：黑盒定义、参考环境、10 个功能点行为契约、数据模型、评估标准 |
| `docs/reference-test-suite.md` | 参考测试套件 T01–T21（Given/When/Then 可执行化，T21 为端到端旅程） |
| `docs/黑盒观察记录.md` | CamCard 黑盒观察记录与无 iPhone 替代观察方案 |
| `docs/规格测试追踪表.md` | 规格 → 测试 → 实现追踪 |
| `docs/UI验收清单.md` | 人工 UI 验收清单 |
| `docs/验证报告.md` | 真实构建/测试/CLI 验证记录（分项、留待验证项） |
| `docs/SDD流程说明.md` | OpenSpec 提案→应用→归档工作流与 TRAE 用法 |
| `openspec/` | OpenSpec 主规格（11 个 capability）与已归档变更（`changes/archive/`，15 个变更） |
| `docs/adr/` | 架构决策记录：0001 名片持久化、0002 联系人导出 |
| `Sources/CardCore/` | 独立核心库：模型、仓库、搜索、校验、Mock、字段提取器、确认流 ViewModel（App 与 swift test 共用同一份源文件） |
| `Sources/CardVision/` | Vision 管线（区域检测/矫正/OCR，CGImage 双平台） |
| `Sources/CardDatasetEvaluator/` | 46 张数据集评估器（双口径输出） |
| `Tests/CardCoreTests/` | 核心单元测试（`swift test` 入口，Package.swift） |
| `iOS/` | SwiftUI App Target：MVVM 视图与视图模型 |
| `UITests/` | Xcode UI 测试（模拟器执行） |
| `scripts/` | 本机（Windows）工具脚本：push_via_api.py（REST 推送）、verify_project.py（静态校验）、verify_dataset.py、patch_pbxproj_w4.py、compare_tree.py |
| `dataset/` | 46 张虚构名片数据集 + Ground Truth + 渲染脚本（v3，W5 扩充检测样本） |

## 立即运行（实验室 macOS）

```bash
# 1. 核心单元测试（完整 Xcode）
cd 2451316-CamCardReplica
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test

# 2. 打开 App（Xcode 打开 CardReplica.xcodeproj，选择 CardReplica scheme，模拟器运行）
open CardReplica.xcodeproj

# 3. 模拟器 UI 测试：Xcode 中选中 CardReplicaUITests，Command-U

# 4. 46 张数据集 Vision 实测（无 Xcode 也可，纯 SwiftPM）
swift run CardDatasetEvaluator --dataset dataset/cards --ground-truth dataset/ground_truth.json --output evaluation-report.json
```

## CI（GitHub Actions，日常替代验证）

CI 是本机（Windows）无法本地编译 SwiftUI/Vision 时的**日常替代验证**手段：CI 全绿表示构建、单测、46 卡数据集评估与模拟器 UI 测试通过，**不等同真机验证**；相机权限弹窗、预览、快门与实拍照片检测链路的真机场景未验证。

推送 `main`/`master` 后自动触发 `.github/workflows/ci.yml`（macos-15 runner，Xcode 16）：

1. `swift build`：CardCore + CardVision + CardDatasetEvaluator 编译通过
2. `swift test`：CardCore + CardVision 单元测试（197 个）
3. `swift run CardDatasetEvaluator`：46 张数据集 Vision 字段级召回/检测率/平均置信度统计，报告上传为 artifact（`vision-evaluation`）
4. `xcodebuild build` + 模拟器 UI 测试（20 个用例覆盖 T01–T20，含 T06b/T20a/T20b，CODE_SIGNING_ALLOWED=NO）
5. 导出 UI 截图并上传 artifact（`ui-screenshots`）
6. 全流程连续录像由 CI 的 `ui-recorded-journey` artifact 提供（单独执行 `testFullJourneyForRecording`，`UI_RECORDING=1` + `-only-testing`，平时默认跳过）

流水线设计意图：CardVisionService 为 CGImage 输入（Foundation/CoreImage/CoreGraphics/Vision），iOS 与 macOS 共用同一份管线代码，因此 CI 在 macOS 上即可完成本机（Windows）无法做的编译、测试与 OCR 实测（数据集为合成名片，非真机实拍）。相机拍摄已实现并通过模拟器构建，未在物理 iPhone 上验证。

## OpenSpec 环境

```bash
npm install
npm run spec:init        # openspec init --tools trae --profile core
npx --no-install openspec validate --all --strict
```

OpenSpec 固定为 1.13.2，与课程案例一致。

## Capabilities (OpenSpec specs)

The main specs now hold 11 capabilities; every `rebuild-v2-*` change has been archived under `openspec/changes/archive/`.

| Capability | Feature | Summary |
|---|---|---|
| `app-shell` | 1 | Native SwiftUI shell rooted at the card holder, no login/network required, deterministic UI-test injection |
| `card-holder` | 1 | Holder list, empty state, add/delete entry points, deterministic search and tag filtering, manual card entry |
| `card-capture` | 2 | Camera capture and photo-library import, in-progress/cancel handling, readable errors without partial saves |
| `card-detection` | 3 | Vision quad detection, perspective correction, manual quad adjustment, four-candidate orientation detection |
| `ocr` | 4 | On-device Vision OCR (zh-Hans + en-US) with a line-level intermediate `OcrResult` |
| `data-model` | 1/5/9 | `BusinessCard` schema, field validation, Codable persistence contract, `OcrResult`, `ExtractedValue` |
| `structured-extraction` | 5 | Deterministic field classification, no fabricated fields, multi-phone slots, provenance and review flags |
| `confirmation` | 6 | Human-in-the-loop review page: editable fields, provenance, empty-card guard, save |
| `card-detail` | 7/8 | Detail with all fields, edit and persist, tag add/remove, confirmed delete |
| `persistence` | 9 | JSON file repository with atomic writes, corruption fallback, image store lifecycle |
| `export` | 10 | VCF 3.0 export (name, company, title, phones, fax, emails, address) via the system file exporter |

## 当前状态（2026-11-08，W1–W6 全部完成）

- 已完成：
  - W1 规格层：spec.md、参考测试套件、黑盒观察记录、数据集与 Ground Truth v3（46 张）。
  - W2 工程骨架：CardCore（模型/仓库/搜索/校验）、名片夹首页、详情页、扫描入口、单测与 UI 测试。
  - W3 Vision 管线：区域检测/透视矫正/OCR（CGImage 双平台，SwiftPM 与 iOS target 共用）+ OpenSpec 变更 `build-capture-and-ocr`。
  - W4 结构化提取与人工校验（Features 5/6，T08–T11）：`CardFieldExtractor`（标签剥离→值形态分桶→语义关键词→词典纠错，先纠错后分类）、`ScanConfirmViewModel`/`ScanConfirmView`（草稿字段、待复核高亮、来源行/置信度、未归类行、底部固定保存/取消操作栏）、数据模型扩展 department/fax、评估器双口径、OpenSpec 变更 `build-field-extraction-and-confirm`。
  - W5 本地持久化与联系人导出（Features 9/10，T18/T19）：`JSONFileCardRepository`（Codable JSON 文件 + 原子写 + 损坏回退）、`CardImageStore`（原图/矫正图 PNG 落盘）、`VCardBuilder`（VCF 3.0 导出）、详情页导出入口与真实原图显示、`AppDependencies` 默认注入文件仓库、T18 杀进程重开 UI 测试、OpenSpec 变更 `build-persistence-and-export`。
  - W6 功能闭环与验收：`CameraCaptureView`（真机相机拍摄）、`QuadAdjustView`（四角手动调整）、T21 端到端旅程测试（保存→编辑→标签→导出→删除）、10 张 UI 截图与对比说明。
  - 作业2 修订（互评反馈，OpenSpec 变更 `revise-from-peer-review`）：相机权限用途声明、事务化保存与图片失败不悬空、识别管线异步可取消、自动四方向纠正、多手机号字段（mobile2/phone2）、公司优先分类修正、复核阈值 0.7→0.5、确认页「调整识别区域」、检测参数放宽与默认框 2% 内缩、名片夹手动新建入口。
  - CI：GitHub Actions 六阶段（swift build → swift test → 46 张数据集 Vision 实测 → xcodebuild → 模拟器 UI 测试 → UI 截图导出）全绿，末轮 run 46366767427（2026-11-30）。
- 46 张实测双口径（评估器输出 evaluation-report.json 与 CI artifact vision-evaluation；run 46366767427，2026-11-30 产物；GT 非空字段 291）：OCR 基线字段召回 88.66%（258/291）→ 提取后 90.38%（263/291），词典纠错命中 10 次，待复核 17 张，失败卡 42/46（含未检测或含未命中字段），平均行置信度 0.6553；矩形检测率 6/46=13.04%（C41–C46 置于背景全部检出；C45 为镜像缺陷重建后的顺时针 90° 旋转样本、C46 边缘遮挡，透视矫正路径 CI 可验证）。12 张旋转卡（C07/C08/C09/C10/C12/C14/C15/C17/C29/C33/C34/C37）四方向投票全部正确（turns 1×3、2×5、3×4，与基线逐卡一致、零回归）。Vision 维持终锁（OCR 主引擎、离线内置）。
- 已知局限：C29 类 OCR 数字级概率错误（字段级 needsReview 复核兜底，不做算法级修复）；真机验证为空（相机/实拍检测链路未在物理 iPhone 执行）；黑盒基线为静态口径（课程材料 + App Store 页面，非 CamCard 8.65.0 真机实测）；**合成数据集检测率不代表真实拍摄场景**——46 张中 40 张名片铺满画面、无独立边界可检，检测率仅反映 placed 子集（C41–C46），真实拍摄需真机验证。
- C45 方向判定保留为已知局限（实验已证不可达，不再实施方向判据）：C45 应取 `turns=3`（`rotate(turns:1)` 为顺时针 90°，重建时已顺时针转过 90°）。四条候选判据全部失效——置信度四向同为 Vision 地板 0.30；宽高比 `[1,0,1,0]` 与真值相反（批次 9 实测后回退）；字符数峰值与结构字段命中峰值都落在错误的 180°；`fieldHits` 只统计"结构字段是否产出非空值"、不校验正确性。批次 9.2 另做两轮上采样实验（400/2×、600/3×）：字符数升到 99–106、整体 OCR 召回升至 91.41%，但四向置信度仍为 0.3333/0.3/0.3333/0.3 与 0.3/0.3/0.325/0.3，未分开；3× 还把整图一并放大，致 18 张卡方向翻转、提取后召回跌至 88.66%。两提交已回退（`ced3971`，tree 与 `a8f2425` 同构）。结论：不为单张卡过拟合判据，避免威胁 12 张已全对的旋转卡。
- 缺陷定位口径：**数据集样本缺陷与识别管线缺陷必须分开定位**。C45 原图曾被误生成为「对角镜像」（transpose：旋转 + 水平翻转），方向投票无法消除镜像，属数据集缺陷；已按水平镜像还原为正向名片后刚性顺时针旋转 90° 重建，原图备份 `docs/evidence/C45-original-transposed.png`，重建脚本 `scripts/repair_c45_dataset_card.py`。
- 待办：真机相机拍摄与实拍照片检测链路。九个 `rebuild-v2-*` 变更、五个历史变更以及 `align-card-holder-spec` 规格对齐变更均已归档（`openspec/changes/archive/`），active 变更清零；`openspec validate --all --strict` 在本机通过（11 capability / 64 requirement，11 passed / 0 failed）。
- 参考版本已锁定：CamCard 8.65.0（官方 App Store id349447615）；真机观察只做差异修订，见 `docs/黑盒观察记录.md`。

## 依据的课程材料

- 作业要求：Homework1/Mobile Application Development Course Assignment-v2.docx
- SDD Demo：OpenSpec_TRAE_HelloWorld_to_iOS_Calculator_Complete_Case（老师完整案例，本工程结构对齐该案例）
- MVVM 课程材料：SwiftUI_MVVM_Observation（@MainActor + ObservableObject + @Published 模式）
